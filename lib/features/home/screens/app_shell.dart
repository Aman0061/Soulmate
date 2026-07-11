import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../moments/screens/moments_feed_screen.dart';
import '../../moments/screens/add_moment_screen.dart';
import 'home_dashboard.dart';
import '../widgets/app_drawer.dart';
import '../../map/screens/live_map_screen.dart';
import '../../profile/screens/profile_screen.dart';

final homeTabIndexProvider = StateProvider<int>((ref) => 0);

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(homeTabIndexProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final screens = [
      const HomeDashboard(),
      const LiveMapScreen(),
      AddMomentScreen(
        onSuccess: () => ref.read(homeTabIndexProvider.notifier).state = 3, // go to Memories
      ),
      const MomentsFeedScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      drawer: AppDrawer(
        onSelectTab: (i) => ref.read(homeTabIndexProvider.notifier).state = i,
      ),
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: _StitchBottomNav(
        currentIndex: currentIndex,
        onTap: (i) => ref.read(homeTabIndexProvider.notifier).state = i,
      ),
    );
  }
}

/// Bottom nav matching user screenshot mockup:
/// • 80px height, 1px border top, white background in light mode
/// • Active item: coral/orange Color(0xFFF35C38)
/// • Inactive item: muted grey Color(0xFFB0AAA0)
/// • No active dot indicator
/// • Center borderless FAB floating above the bar with a red shadow
class _StitchBottomNav extends StatelessWidget {
  const _StitchBottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final navBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    return Container(
      height: AppSpacing.navHeight + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(color: borderCol, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              activeIcon: Icons.home_rounded,
              inactiveIcon: Icons.home_outlined,
              label: 'Главная',
              isActive: currentIndex == 0,
              onTap: () => onTap(0),
            ),
            _NavItem(
              activeIcon: Icons.location_on_rounded,
              inactiveIcon: Icons.location_on_outlined,
              label: 'Карта',
              isActive: currentIndex == 1,
              onTap: () => onTap(1),
            ),

            // ── Center FAB ──
            _CenterFab(onTap: () {
              // Opens Add Moment flow
              onTap(2);
            }),

            _NavItem(
              activeIcon: Icons.image_rounded,
              inactiveIcon: Icons.image_outlined,
              label: 'Моменты',
              isActive: currentIndex == 3,
              onTap: () => onTap(3),
            ),
            _NavItem(
              activeIcon: Icons.favorite_rounded,
              inactiveIcon: Icons.favorite_border_rounded,
              label: 'Профиль',
              isActive: currentIndex == 4,
              onTap: () => onTap(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final activeColor = const Color(0xFFF35C38);
    final inactiveColor = isDark ? const Color(0xFF8E8A82) : const Color(0xFFB0AAA0);
    final color = isActive ? activeColor : inactiveColor;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isActive ? 1.05 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isActive ? activeIcon : inactiveIcon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.manrope(
                color: color,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.1,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Center elevated FAB button — raised above the nav bar
class _CenterFab extends StatelessWidget {
  const _CenterFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = const Color(0xFFF35C38);

    return GestureDetector(
      onTap: onTap,
      child: Transform.translate(
        offset: const Offset(0, -14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.35),
                offset: const Offset(0, 6),
                blurRadius: 12,
                spreadRadius: -2,
              )
            ],
          ),
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFF35C38),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}
