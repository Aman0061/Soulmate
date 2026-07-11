import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/models/models.dart';
import 'couple_setup_flow.dart';
import 'auth_screen.dart';
import '../../home/screens/app_shell.dart';

class MatchScreen extends ConsumerStatefulWidget {
  const MatchScreen({super.key});

  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen> with SingleTickerProviderStateMixin {
  final _codeController = TextEditingController();
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  
  bool _showSuccessOverlay = false;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.2).chain(CurveTween(curve: Curves.easeOut)), weight: 50),
      TweenSequenceItem(tween: Tween<double>(begin: 1.2, end: 1.0).chain(CurveTween(curve: Curves.easeIn)), weight: 50),
    ]).animate(_heartController);

    // If couple is already active on load, show success overlay immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(authProvider);
      if (state.couple != null && state.couple!.status == CoupleStatus.active) {
        setState(() {
          _showSuccessOverlay = true;
        });
        _heartController.repeat();
      }
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _heartController.dispose();
    super.dispose();
  }

  Future<void> _createInvite() async {
    final auth = ref.read(authProvider.notifier);
    // Create couple starting today
    await auth.createCouple(DateTime.now());
  }

  Future<void> _connect() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    final auth = ref.read(authProvider.notifier);
    await auth.acceptInvite(code);

    if (!mounted) return;

    final state = ref.read(authProvider);
    if (state.error != null) {
      AppToast.show(context, state.error!, isError: true);
    } else if (state.couple != null && state.couple!.status == CoupleStatus.active) {
      setState(() {
        _showSuccessOverlay = true;
      });
      _heartController.repeat();
    }
  }

  void _proceedToHome() {
    final authState = ref.read(authProvider);
    // Only the partner who created the couple/invite (user1) walks through
    // the setup wizard (start date, milestone, special dates) -- both
    // partners used to land there independently right after matching, and
    // whoever finished first would overwrite the couple row mid-edit for
    // the other, causing a realtime update to land on them while they were
    // still filling out the same form. The partner who joined via invite
    // code (user2) just goes straight to the shared space; the couple
    // already has sensible defaults (today's date, "dating") the moment it
    // was created.
    final isCreator = authState.couple?.user1Id == authState.user?.id;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => isCreator ? const CoupleSetupFlow() : const AppShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final bgCard = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderInput = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    // React to the partner accepting the invite in real time (the inviting
    // side never calls _connect(), so it must catch the couple turning
    // active via the realtime stream instead).
    ref.listen(authProvider, (prev, next) {
      final becameActive = next.couple?.status == CoupleStatus.active &&
          prev?.couple?.status != CoupleStatus.active;
      if (becameActive && !_showSuccessOverlay) {
        setState(() => _showSuccessOverlay = true);
        _heartController.repeat();
      }
    });

    if (_showSuccessOverlay) {
      return Scaffold(
        backgroundColor: scaffoldBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Text(
                  'Вы соединены! 🎉',
                  style: GoogleFonts.manrope(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Добро пожаловать в ваше общее цифровое гнездышко.',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                
                // Avatars and Heart Animation
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // My Avatar
                    AppAvatar(
                      radius: 40,
                      url: authState.user?.avatarUrl,
                      fallbackLetter: authState.user?.name ?? 'В',
                    ),
                    
                    // Animated Heart
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ScaleTransition(
                        scale: _heartScale,
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFDECE5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF35C38).withValues(alpha: 0.2),
                                blurRadius: 16,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.favorite_rounded,
                            color: Color(0xFFF35C38),
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                    
                    // Partner Avatar
                    AppAvatar(
                      radius: 40,
                      url: authState.partner?.avatarUrl,
                      fallbackLetter: authState.partner?.name ?? 'П',
                    ),
                  ],
                ),
                
                const Spacer(),
                ElevatedButton(
                  onPressed: _proceedToHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF35C38),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                    elevation: 0,
                  ),
                  child: Text(
                    'Войти в наше пространство',
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        title: Text(
          'Связать пару',
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFFF35C38)),
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Свяжите ваши устройства',
                style: GoogleFonts.manrope(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Отправьте код вашему партнёру или введите его код ниже, чтобы объединить ваши аккаунты.',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Code Display Card (if created)
              if (authState.couple != null) ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: bgCard,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Ваш пригласительный код:',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        authState.couple!.inviteCode,
                        style: GoogleFonts.manrope(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          color: const Color(0xFFF35C38),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Статус: Ожидание подключения партнёра...',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          color: textSecondary,
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ] else ...[
                ElevatedButton(
                  onPressed: authState.isLoading ? null : _createInvite,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF35C38),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    elevation: 0,
                  ),
                  child: authState.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          'Сгенерировать пригласительный код',
                          style: GoogleFonts.manrope(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                ),
                const SizedBox(height: 24),
              ],

              // Divider
              Row(
                children: [
                  Expanded(child: Divider(color: borderInput, thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'ИЛИ',
                      style: GoogleFonts.manrope(
                        color: textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: borderInput, thickness: 1)),
                ],
              ),
              const SizedBox(height: 24),

              // Enter partner's code input
              Text(
                'Ввести код партнёра:',
                style: GoogleFonts.manrope(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderInput, width: 0.5),
                ),
                child: TextField(
                  controller: _codeController,
                  style: GoogleFonts.manrope(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    hintText: 'Пример: LOVE-777',
                    hintStyle: GoogleFonts.manrope(color: textSecondary.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.w500),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: authState.isLoading ? null : _connect,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF35C38),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 0,
                ),
                child: authState.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Text(
                        'Связать',
                        style: GoogleFonts.manrope(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
              ),
              
              const SizedBox(height: 32),
              // Demo helper tip
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFFAF0EB),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : const Color(0xFFFDECE5),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFFF35C38),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Быстрое подключение: Сгенерируй код на одном аккаунте (например, Alice) и введи его на другом (например, Bob), или введи код «LOVE-777» для мгновенной связи с Бобом.',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
