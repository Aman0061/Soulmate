import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../auth/screens/auth_screen.dart';
import '../../profile/screens/settings_screen.dart';
import '../../capsules/screens/time_capsules_screen.dart';
import '../../wishlist/screens/wishlist_screen.dart';
import '../../anniversaries/screens/anniversaries_screen.dart';
import '../../stats/screens/stats_screen.dart';
import '../../achievements/screens/achievements_screen.dart';
import '../../../core/providers/achievements_provider.dart';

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
            color: isDark ? AppColors.darkBorder : AppColors.surfaceContainerLowest, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 4),
            blurRadius: 8,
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
          child: Icon(Icons.person_rounded, color: theme.primaryColor, size: 20),
        )
      : _StripedPlaceholder(
          width: radius * 2,
          height: radius * 2,
          stripeColor: stripeColor,
          backgroundColor: backgroundColor,
        );
}

class AppDrawer extends ConsumerWidget {
  const AppDrawer({
    super.key,
    required this.onSelectTab,
  });

  final ValueChanged<int> onSelectTab;

  int _daysTogether(DateTime start) {
    return DateTime.now().difference(start).inDays;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final achievementsState = ref.watch(achievementsProvider);
    final unseenCount = achievementsState.maybeWhen(
      data: (unlockedMap) => unlockedMap.values.where((data) => data['seen'] == false).length,
      orElse: () => 0,
    );

    final userName = authState.user?.name ?? 'Вы';
    final partnerName = authState.partner?.name ?? 'Партнёр';
    final couple = authState.couple;
    final days = couple != null ? _daysTogether(couple.startedAt) : 365;

    // Theme responsive colors
    final tileText = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final tileMuted = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final drawerBg = isDark ? AppColors.surfaceDark : Colors.white;
    final headerBg = isDark ? const Color(0xFF1E1E2E) : const Color(0xFFFDECE5);
    final dividerColor = isDark ? const Color(0xFF2E2F43) : const Color(0xFFF1ECE6);

    return Drawer(
      backgroundColor: drawerBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          // ── Header Card ──
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              bottom: 24,
              left: 24,
              right: 24,
            ),
            decoration: BoxDecoration(
              color: headerBg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _AvatarWithBorder(
                      radius: 28,
                      url: authState.user?.avatarUrl ?? '',
                      stripeColor: const Color(0xFFF5EFEB),
                      backgroundColor: const Color(0xFFFAF1EB),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Color(0xFFF35C38),
                          size: 14,
                        ),
                      ),
                    ),
                    _AvatarWithBorder(
                      radius: 28,
                      url: authState.partner?.avatarUrl ?? '',
                      stripeColor: const Color(0xFFEEDFD7),
                      backgroundColor: const Color(0xFFF7ECE6),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Names (lowercase matching mockup)
                Text(
                  '${userName.toLowerCase()} & ${partnerName.toLowerCase()}',
                  style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: tileText,
                  ),
                ),
                const SizedBox(height: 4),
                // Days counter
                Text(
                  '$days дней вместе 🤎',
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tileMuted,
                  ),
                ),
              ],
            ),
          ),

          // ── Menu List ──
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              children: [
                // OUR STORY section
                _buildSectionLabel('НАША ИСТОРИЯ'),
                const SizedBox(height: 8),

                // Statistics
                _buildDrawerTile(
                  icon: Icons.bar_chart_rounded,
                  title: 'Статистика',
                  color: tileText,
                  backgroundColor: Colors.transparent,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StatsScreen(),
                      ),
                    );
                  },
                ),

                // Achievements
                _buildDrawerTile(
                  icon: Icons.emoji_events_outlined,
                  title: 'Достижения',
                  color: tileText,
                  badgeText: unseenCount > 0 ? '$unseenCount новых' : null,
                  badgeColor: const Color(0xFFF35C38),
                  badgeTextColor: Colors.white,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AchievementsScreen(),
                      ),
                    );
                  },
                ),

                // Time Capsule
                _buildDrawerTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'Капсула времени',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TimeCapsulesScreen(),
                      ),
                    );
                  },
                ),

                // Wish List (Sparkle star)
                _buildDrawerTile(
                  icon: Icons.auto_awesome,
                  title: 'Список желаний',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WishlistScreen()),
                    );
                  },
                ),

                // Anniversary (Inventory box)
                _buildDrawerTile(
                  icon: Icons.inventory_2_outlined,
                  title: 'Годовщины',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AnniversariesScreen()),
                    );
                  },
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Divider(color: dividerColor, height: 1),
                ),

                // APP section
                _buildSectionLabel('ПРИЛОЖЕНИЕ'),
                const SizedBox(height: 8),

                // Settings (Sun icon)
                _buildDrawerTile(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Настройки',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),

                // Share Soulmate
                _buildDrawerTile(
                  icon: Icons.share_outlined,
                  title: 'Поделиться',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    AppToast.show(context, 'Ссылка на приложение Soulmate скопирована! 🔗');
                  },
                ),

                // Rate the app
                _buildDrawerTile(
                  icon: Icons.star_outline_rounded,
                  title: 'Оценить',
                  color: tileText,
                  hasArrow: true,
                  onTap: () {
                    Navigator.pop(context);
                    _showRatingDialog(context);
                  },
                ),
              ],
            ),
          ),

          // ── Logout Button ──
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: _buildDrawerTile(
              icon: Icons.logout_rounded,
              title: 'Выйти из аккаунта',
              color: const Color(0xFFF35C38),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                    (route) => false,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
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

  Widget _buildDrawerTile({
    required IconData icon,
    required String title,
    required Color color,
    Color? backgroundColor,
    String? badgeText,
    Color? badgeColor,
    Color? badgeTextColor,
    bool hasArrow = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Material(
        color: backgroundColor ?? Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeTextColor ?? Colors.white,
                      ),
                    ),
                  ),
                if (hasArrow)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFB0AAA0),
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showRatingDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Оцените Soulmate', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Пожалуйста, поставьте оценку нашему приложению:'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: const Icon(Icons.star_border_rounded, size: 36, color: Colors.amber),
                    onPressed: () {
                      Navigator.pop(context);
                      AppToast.show(
                        context,
                        'Спасибо за вашу оценку!',
                        icon: Icons.star_rounded,
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
