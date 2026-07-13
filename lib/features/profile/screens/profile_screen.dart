import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/pin_provider.dart';
import '../../../core/models/models.dart';
import '../../auth/screens/auth_screen.dart';
import '../../auth/screens/pin_setup_screen.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';

class _StripedPlaceholder extends StatelessWidget {
  final double width;
  final double height;
  final Color stripeColor;
  final Color backgroundColor;

  const _StripedPlaceholder({
    required this.width,
    required this.height,
    required this.stripeColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: backgroundColor,
      child: CustomPaint(
        painter: _StripesPainter(stripeColor: stripeColor),
      ),
    );
  }
}

class _StripesPainter extends CustomPainter {
  final Color stripeColor;
  _StripesPainter({required this.stripeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke;

    final double step = 28.0;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
    for (double i = -size.height; i < size.width + size.height; i += step) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AvatarWithBorder extends StatelessWidget {
  const _AvatarWithBorder({
    required this.url,
    required this.radius,
    this.stripeColor = const Color(0xFFF5EFEB),
    this.backgroundColor = const Color(0xFFFAF1EB),
  });

  final String url;
  final double radius;
  final Color stripeColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.surfaceContainerLowest, width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipOval(
        child: url.isNotEmpty
            ? Image.network(url, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(theme, isDark))
            : _placeholder(theme, isDark),
      ),
    );
  }

  Widget _placeholder(ThemeData theme, bool isDark) => isDark
      ? Container(
          color: AppColors.darkSurface,
          alignment: Alignment.center,
          child: Icon(Icons.person_rounded, color: theme.primaryColor, size: 28),
        )
      : _StripedPlaceholder(
          width: radius * 2,
          height: radius * 2,
          stripeColor: stripeColor,
          backgroundColor: backgroundColor,
        );
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  int _daysTogether(DateTime start) {
    return DateTime.now().difference(start).inDays;
  }

  String _getMilestoneText(CoupleMilestone milestone) {
    switch (milestone) {
      case CoupleMilestone.dating:
        return 'Встречаемся 💘';
      case CoupleMilestone.inRelationship:
        return 'В отношениях 💑';
      case CoupleMilestone.engaged:
        return 'Помолвлены 💍';
      case CoupleMilestone.married:
        return 'В браке 💒';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);
    final momentsState = ref.watch(momentsProvider);

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    final user = authState.user;
    final couple = authState.couple;
    final days = couple != null ? _daysTogether(couple.startedAt) : 0;
    final momentsCount = momentsState.moments.length;
    final uniquePlaces = momentsState.moments.map((m) => m.locationName).where((l) => l != null && l.isNotEmpty).toSet().length;

    // Dynamic Anniversary calculations
    final DateTime startedAt = couple?.startedAt ?? DateTime.now();
    final String startedAtStr = couple != null
        ? DateFormat('d MMMM yyyy г.', 'ru').format(startedAt)
        : '—';
        
    DateTime nextAnniversary = DateTime(DateTime.now().year, startedAt.month, startedAt.day);
    if (nextAnniversary.isBefore(DateTime.now())) {
      nextAnniversary = DateTime(DateTime.now().year + 1, startedAt.month, startedAt.day);
    }
    final int daysUntilAnniversary = nextAnniversary.difference(DateTime.now()).inDays;
    final String nextAnniversaryStr = DateFormat('d MMMM yyyy г.', 'ru').format(nextAnniversary);
    
    // First kiss dynamic calculation (default: startedAt + 7 days)
    final String firstKissStr = couple != null
        ? DateFormat('d MMMM yyyy г.', 'ru').format(startedAt.add(const Duration(days: 7)))
        : '—';

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.menu_rounded, color: isDark ? Colors.white : const Color(0xFF1D1B20), size: 26),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: Text(
          'Профиль',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              // ── Avatar ──
              Center(
                child: _AvatarWithBorder(
                  radius: 60,
                  url: user?.avatarUrl ?? '',
                  stripeColor: const Color(0xFFF5EFEB),
                  backgroundColor: const Color(0xFFFAF1EB),
                ),
              ),

              const SizedBox(height: 16),

              // ── User Name (lowercase) ──
              Center(
                child: Text(
                  (user?.name ?? 'aman').toLowerCase(),
                  style: GoogleFonts.manrope(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // ── Relationship Badge ──
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECE5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFFF35C38),
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        authState.partner != null ? 'В паре с @${authState.partner!.name}' : 'В отношениях',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFF35C38),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // ── Stats Container ──
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      offset: const Offset(0, 4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCol('$momentsCount', 'МОМЕНТЫ', textPrimary, textSecondary),
                    Container(height: 32, width: 1, color: borderCol),
                    _buildStatCol('$days', 'ДНЕЙ ВМЕСТЕ', const Color(0xFFF35C38), textSecondary, isCountHighlight: true),
                    Container(height: 32, width: 1, color: borderCol),
                    _buildStatCol('$uniquePlaces', 'МЕСТА', textPrimary, textSecondary),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── OUR SPECIAL DATES ──
              _buildSectionLabel('НАШИ ОСОБЫЕ ДАТЫ'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      offset: const Offset(0, 4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildDateTile(
                      emoji: '💖',
                      title: 'Первое свидание',
                      subtitle: startedAtStr,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                    _buildDivider(borderCol),
                    _buildDateTile(
                      emoji: '💋',
                      title: 'Первый поцелуй',
                      subtitle: firstKissStr,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                    _buildDivider(borderCol),
                    _buildDateTile(
                      emoji: '📅',
                      title: 'Годовщина',
                      subtitle: '$nextAnniversaryStr · ',
                      redSubtitle: 'через $daysUntilAnniversary дн.',
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── MY ACCOUNT ──
              _buildSectionLabel('МОЙ АККАУНТ'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      offset: const Offset(0, 4),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildAccountTile('Редактировать профиль', textPrimary, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                      );
                    }),
                    _buildDivider(borderCol),
                    _buildAccountTile('Уведомления', textPrimary, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsScreen(title: 'Уведомления')),
                      );
                    }),
                    _buildDivider(borderCol),
                    _buildThemeToggleTile(context, ref, textPrimary, textSecondary),
                    _buildDivider(borderCol),
                    _buildAccountTile('Конфиденциальность', textPrimary, () {
                      _showStubSnackBar(context, 'Настройки приватности в разработке 🚀');
                    }),
                    _buildDivider(borderCol),
                    _buildPinToggleTile(context, ref, textPrimary, textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Centered log out button below the card
              Center(
                child: TextButton(
                  onPressed: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthScreen()),
                        (route) => false,
                      );
                    }
                  },
                  child: Text(
                    'Выйти из аккаунта',
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFF35C38),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: const Color(0xFFB0AAA0),
        ),
      ),
    );
  }

  Widget _buildDivider(Color color) {
    return Divider(color: color, height: 1, indent: 16, endIndent: 16);
  }

  Widget _buildStatCol(String count, String label, Color countColor, Color labelColor, {bool isCountHighlight = false}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            count,
            style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: countColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.manrope(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFB0AAA0),
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDateTile({
    required String emoji,
    required String title,
    required String subtitle,
    String? redSubtitle,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          // Emoji Container
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFDECE5),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                    children: [
                      TextSpan(text: subtitle),
                      if (redSubtitle != null)
                        TextSpan(
                          text: redSubtitle,
                          style: const TextStyle(color: Color(0xFFF35C38), fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTile(String title, Color textColor, VoidCallback onTap) {
    return ListTile(
      title: Text(
        title,
        style: GoogleFonts.manrope(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0AAA0), size: 20),
      onTap: onTap,
    );
  }

  void _showStubSnackBar(BuildContext context, String text) {
    AppToast.show(context, text);
  }

  Future<void> _handlePinToggle(BuildContext context, WidgetRef ref, bool enable) async {
    final mode = enable ? PinSetupMode.create : PinSetupMode.confirmToDisable;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PinSetupScreen(mode: mode)),
    );
  }

  Widget _buildPinToggleTile(BuildContext context, WidgetRef ref, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'PIN-код',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: ref.watch(pinProvider),
              onChanged: (v) => _handlePinToggle(context, ref, v),
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFFF35C38),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Colors.grey.shade300,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              thumbIcon: WidgetStateProperty.resolveWith<Icon?>((Set<WidgetState> states) {
                if (states.contains(WidgetState.selected)) {
                  return const Icon(Icons.check_rounded, color: Color(0xFFF35C38), size: 16);
                }
                return null;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeToggleTile(BuildContext context, WidgetRef ref, Color textPrimary, Color textSecondary) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Темная тема',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: isDark,
              onChanged: (v) {
                ref.read(themeProvider.notifier).toggleTheme();
              },
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFFF35C38),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Colors.grey.shade300,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              thumbIcon: WidgetStateProperty.resolveWith<Icon?>((Set<WidgetState> states) {
                if (states.contains(WidgetState.selected)) {
                  return const Icon(Icons.check_rounded, color: Color(0xFFF35C38), size: 16);
                }
                return null;
              }),
            ),
          ),
        ],
      ),
    );
  }
}
