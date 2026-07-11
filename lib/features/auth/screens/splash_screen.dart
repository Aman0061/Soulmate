import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/pin_provider.dart';
import 'onboarding_screen.dart';
import 'pin_lock_screen.dart';
import '../../home/screens/app_shell.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    // Heartbeat pulse matching Stitch spec
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.15)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 30),
      TweenSequenceItem(
          tween: Tween(begin: 1.15, end: 1.08)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 20),
      TweenSequenceItem(
          tween: Tween(begin: 1.08, end: 1.2)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 30),
      TweenSequenceItem(
          tween: Tween(begin: 1.2, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 20),
    ]).animate(_controller);

    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    final minDelay = Future.delayed(const Duration(milliseconds: 2800));

    // AuthNotifier's constructor kicks off an async session check
    // (_initializeAuth) that can involve several sequential network calls
    // (profile, couple, partner). Reading its state right after a fixed
    // timer -- without checking isLoading -- meant that on a slow network
    // the check could still be mid-flight (isLoading: true, user: null)
    // when we looked, and an already-logged-in user got sent to onboarding
    // instead of home. Wait for it to actually finish instead, capped at 8s
    // so a genuinely dead network doesn't strand the user on the splash
    // screen forever.
    if (ref.read(authProvider).isLoading) {
      final authReady = Completer<void>();
      final subscription = ref.listenManual<AuthState>(authProvider, (prev, next) {
        if (!next.isLoading && !authReady.isCompleted) {
          authReady.complete();
        }
      });
      await authReady.future.timeout(const Duration(seconds: 8), onTimeout: () {});
      subscription.close();
    }

    await minDelay;
    if (!mounted) return;

    final authState = ref.read(authProvider);

    if (authState.user == null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
      return;
    }

    final hasPin = await ref.read(pinProvider.notifier).hasPin();
    if (!mounted) return;

    if (hasPin) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PinLockScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EC),
      body: Stack(
        children: [
          // ── Ambient blobs (Stitch design) ──
          Positioned(
            top: -100,
            left: -80,
            child: Container(
              width: 320,
              height: 320,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFAF0EB),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            right: -80,
            child: Container(
              width: 360,
              height: 360,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFDECE5),
              ),
            ),
          ),

          // ── Center content ──
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Heart icon with heartbeat animation
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFAF0EB),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF35C38).withValues(alpha: 0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: Color(0xFFF35C38),
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // App name
                Text(
                  'Soulmate',
                  style: GoogleFonts.manrope(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1D1B20),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Любовь в каждом мгновении',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF7D7A74),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
