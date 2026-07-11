import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/pin_provider.dart';
import '../../home/screens/app_shell.dart';
import '../widgets/pin_pad.dart';
import 'auth_screen.dart';

class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({super.key});

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  String? _error;
  int _resetCounter = 0;

  Future<void> _handleCompleted(String pin) async {
    final ok = await ref.read(pinProvider.notifier).verify(pin);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    } else {
      setState(() {
        _error = 'Неверный PIN-код';
        _resetCounter++;
      });
    }
  }

  Future<void> _forgotPin() async {
    await ref.read(authProvider.notifier).logout();
    await ref.read(pinProvider.notifier).clearPin();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3EC),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: PinPad(
                  key: ValueKey(_resetCounter),
                  title: 'Введите PIN-код',
                  errorText: _error,
                  onCompleted: _handleCompleted,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: TextButton(
                onPressed: _forgotPin,
                child: Text(
                  'Забыли PIN? Выйти из аккаунта',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF7D7A74),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
