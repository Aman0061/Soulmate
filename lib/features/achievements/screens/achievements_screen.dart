import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/models/achievement_model.dart';
import '../../../core/providers/achievements_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/wishlist_provider.dart';
import '../../../core/providers/capsules_provider.dart';

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    // Run check and unlock achievements on startup, then show overlay for any new unlocks
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notifier = ref.read(achievementsProvider.notifier);
      final newlyUnlocked = await notifier.checkAndUnlock();
      if (newlyUnlocked.isNotEmpty) {
        for (final key in newlyUnlocked) {
          final def = AchievementDefinition.allAchievements.firstWhere((a) => a.key == key);
          _showUnlockAnimation(def);
        }
      }

      // Mark all unseen achievements as seen
      final stateVal = ref.read(achievementsProvider).value;
      if (stateVal != null) {
        stateVal.forEach((key, data) {
          if (data['seen'] == false) {
            notifier.markAsSeen(key);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _showUnlockAnimation(AchievementDefinition def) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(def.emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🏆 Новое достижение!',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  Text(
                    def.title,
                    style: GoogleFonts.dmSans(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: primaryColor,
        duration: const Duration(seconds: 3),
      ),
    );

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Unlock',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (ctx, anim1, anim2) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 400),
              builder: (context, val, child) {
                final scale = val * 1.1;
                final finalScale = scale > 1.0 ? 1.0 - (scale - 1.0) : scale;
                return Transform.scale(
                  scale: finalScale.clamp(0.0, 1.1),
                  child: child,
                );
              },
              child: Container(
                width: 290,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: const Color(0xFFFFD700), width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.45),
                      blurRadius: 30,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    Text(
                      'НОВОЕ ДОСТИЖЕНИЕ!',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFFFD700),
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      def.emoji,
                      style: const TextStyle(fontSize: 60),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      def.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1D1B20),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      def.description,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                      ),
                      child: Text(
                        'Отлично!',
                        style: GoogleFonts.dmSans(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- Helper Streak Calculations ---
  int _calculateRecordStreak(List<MomentModel> moments) {
    if (moments.isEmpty) return 0;
    
    final dates = moments.map((m) {
      final local = m.createdAt.toLocal();
      return DateTime(local.year, local.month, local.day);
    }).toSet().toList();
    
    dates.sort();
    
    int maxStreak = 0;
    int currentStreak = 0;
    DateTime? prevDate;
    
    for (final date in dates) {
      if (prevDate == null) {
        currentStreak = 1;
      } else {
        final diff = date.difference(prevDate).inDays;
        if (diff == 1) {
          currentStreak++;
        } else if (diff > 1) {
          if (currentStreak > maxStreak) {
            maxStreak = currentStreak;
          }
          currentStreak = 1;
        }
      }
      prevDate = date;
    }
    
    if (currentStreak > maxStreak) {
      maxStreak = currentStreak;
    }
    
    return maxStreak;
  }

  int _extractCitiesCount(List<MomentModel> moments) {
    final Set<String> cities = {};
    for (final moment in moments) {
      final loc = moment.locationName;
      if (loc == null || loc.trim().isEmpty) continue;
      
      final parts = loc.split(',');
      if (parts.length > 1) {
        final cityCandidate = parts[parts.length - 1].trim();
        final countries = {
          'россия', 'russia', 'франция', 'france', 'сша', 'usa',
          'германия', 'germany', 'казахстан', 'kazakhstan', 'украина', 'ukraine'
        };
        if (countries.contains(cityCandidate.toLowerCase())) {
          cities.add(parts[parts.length - 2].trim().toLowerCase());
        } else {
          cities.add(cityCandidate.toLowerCase());
        }
      } else {
        final words = loc.trim().split(' ');
        if (words.isNotEmpty) {
          cities.add(words.last.toLowerCase());
        }
      }
    }
    return cities.isNotEmpty ? cities.length : (moments.isNotEmpty ? 1 : 0);
  }

  int _getAchievementProgress(
    AchievementDefinition def,
    int momentsCount,
    int maxStreak,
    int uniquePlacesCount,
    int citiesCount,
    int daysTogether,
    int momentsWithDescCount,
  ) {
    switch (def.key) {
      case 'moments_10':
      case 'moments_50':
      case 'moments_100':
      case 'moments_365':
        return momentsCount;

      case 'streak_3':
      case 'streak_7':
      case 'streak_30':
      case 'streak_100':
      case 'streak_365':
        return maxStreak;

      case 'places_5':
        return uniquePlacesCount;
      case 'cities_3':
      case 'cities_5':
        return citiesCount;

      case 'days_30':
      case 'days_180':
      case 'days_365':
      case 'days_730':
        return daysTogether;

      case 'moments_with_description':
        return momentsWithDescCount;

      default:
        return 0;
    }
  }

  IconData _getAchievementIcon(String key) {
    switch (key) {
      case 'first_match':
        return Icons.favorite_rounded;
      case 'first_moment':
        return Icons.crop_original_rounded;
      case 'first_wishlist':
        return Icons.mail_rounded;
      case 'first_capsule':
        return Icons.alarm_rounded;
      default:
        if (key.contains('moment')) {
          return Icons.photo_library_outlined;
        } else if (key.contains('streak')) {
          return Icons.local_fire_department_outlined;
        } else if (key.contains('place') || key.contains('city')) {
          return Icons.explore_outlined;
        } else if (key.contains('days') || key.contains('time')) {
          return Icons.favorite_border_rounded;
        } else if (key.contains('romantic')) {
          return Icons.favorite_rounded;
        } else {
          return Icons.emoji_events_outlined;
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Background colors as per specifications
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final primaryColor = Theme.of(context).primaryColor;

    final achievementsState = ref.watch(achievementsProvider);
    final moments = ref.watch(momentsProvider).moments;
    ref.watch(wishlistProvider);
    ref.watch(capsulesProvider);
    final couple = ref.watch(authProvider).couple;

    final startedAt = couple?.startedAt ?? DateTime.now();
    final daysTogether = DateTime.now().difference(startedAt).inDays;
    final momentsCount = moments.length;
    final maxStreak = _calculateRecordStreak(moments);
    final uniquePlacesCount = moments
        .map((m) => m.locationName)
        .where((l) => l != null && l.trim().isNotEmpty)
        .toSet()
        .length;
    final citiesCount = _extractCitiesCount(moments);
    final momentsWithDescCount = moments.where((m) => m.description.trim().isNotEmpty).length;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Достижения',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
      ),
      body: achievementsState.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFF35C38))),
        error: (err, stack) => Center(child: Text('Ошибка загрузки: $err')),
        data: (unlockedMap) {
          final unlockedCount = unlockedMap.length;
          final totalCount = AchievementDefinition.allAchievements.length;

          // Group definitions by category
          final Map<String, List<AchievementDefinition>> grouped = {
            'first_steps': [],
            'moments': [],
            'streaks': [],
            'geography': [],
            'time': [],
            'romantic': [],
            'legendary': [],
          };

          for (final def in AchievementDefinition.allAchievements) {
            if (grouped.containsKey(def.category)) {
              grouped[def.category]!.add(def);
            }
          }

          final categoryNames = {
            'first_steps': 'ПЕРВЫЕ ШАГИ',
            'moments': 'МОМЕНТЫ',
            'streaks': 'СТРИКИ',
            'geography': 'ГЕОГРАФИЯ',
            'time': 'ВРЕМЯ ВМЕСТЕ',
            'romantic': 'РОМАНТИЧЕСКИЕ',
            'legendary': 'ЛЕГЕНДАРНЫЕ',
          };

          int slideIndex = 0;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Journey Progress Card ──
                _FadeInSlide(
                  index: slideIndex++,
                  controller: _animController,
                  child: _buildProgressCard(
                    unlockedCount,
                    totalCount,
                    isDark,
                    surface,
                    textSecondary,
                    primaryColor,
                  ),
                ),

                const SizedBox(height: 24),

                // ── Grouped Categories ──
                ...grouped.entries.map((entry) {
                  final catKey = entry.key;
                  final list = entry.value;
                  final header = categoryNames[catKey] ?? catKey.toUpperCase();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      _FadeInSlide(
                        index: slideIndex++,
                        controller: _animController,
                        child: Text(
                          header,
                          style: GoogleFonts.manrope(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: const Color(0xFFB0AAA0),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildGrid(
                        list,
                        unlockedMap,
                        momentsCount,
                        maxStreak,
                        uniquePlacesCount,
                        citiesCount,
                        daysTogether,
                        momentsWithDescCount,
                        isDark,
                        surface,
                        textPrimary,
                        textSecondary,
                        primaryColor,
                      ),
                    ],
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressCard(
    int unlocked,
    int total,
    bool isDark,
    Color surface,
    Color textSecondary,
    Color primaryColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF25253A) : const Color(0xFFF1ECE6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Прогресс достижений',
                style: GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20),
                ),
              ),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '$unlocked ',
                      style: GoogleFonts.manrope(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFF35C38),
                      ),
                    ),
                    TextSpan(
                      text: 'из $total',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFB0AAA0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 8,
              child: LinearProgressIndicator(
                value: total > 0 ? unlocked / total : 0,
                backgroundColor: isDark ? const Color(0xFF2E2E3E) : const Color(0xFFF1ECE6),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF35C38)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(
    List<AchievementDefinition> list,
    Map<String, Map<String, dynamic>> unlockedMap,
    int momentsCount,
    int maxStreak,
    int uniquePlacesCount,
    int citiesCount,
    int daysTogether,
    int momentsWithDescCount,
    bool isDark,
    Color surface,
    Color textPrimary,
    Color textSecondary,
    Color primaryColor,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, i) {
        final def = list[i];
        final isUnlocked = unlockedMap.containsKey(def.key);
        final entry = unlockedMap[def.key];
        final dateUnlocked = (isUnlocked && entry != null)
            ? entry['unlocked_at'] as DateTime?
            : null;

        final currentProgress = _getAchievementProgress(
          def,
          momentsCount,
          maxStreak,
          uniquePlacesCount,
          citiesCount,
          daysTogether,
          momentsWithDescCount,
        );

        return _buildBadgeCard(
          def,
          isUnlocked,
          dateUnlocked,
          currentProgress,
          isDark,
          surface,
          textPrimary,
          textSecondary,
          primaryColor,
        );
      },
    );
  }

  Widget _buildBadgeCard(
    AchievementDefinition def,
    bool isUnlocked,
    DateTime? dateUnlocked,
    int currentProgress,
    bool isDark,
    Color surface,
    Color textPrimary,
    Color textSecondary,
    Color primaryColor,
  ) {
    String dateStr = '?';
    if (isUnlocked && dateUnlocked != null) {
      dateStr = DateFormat('dd.MM.yy').format(dateUnlocked.toLocal());
    }

    final cardBorderColor = isUnlocked ? const Color(0xFFF35C38) : (isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6));
    final circleBgColor = isUnlocked ? const Color(0xFFFDECE5) : (isDark ? const Color(0xFF2E2E3E) : const Color(0xFFF5F5F5));
    final iconColor = isUnlocked ? const Color(0xFFF35C38) : (isDark ? AppColors.darkTextMuted : const Color(0xFFB0AAA0));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: isUnlocked ? surface : (isDark ? const Color(0xFF1E1E2E) : Colors.white.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: cardBorderColor,
          width: isUnlocked ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Circle Icon Container
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: circleBgColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              _getAchievementIcon(def.key),
              color: iconColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          // Title
          Text(
            def.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isUnlocked ? textPrimary : textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          // Unlock info or progress
          if (isUnlocked)
            Text(
              dateStr,
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFB0AAA0),
              ),
            )
          else if (def.targetCount != null)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 5,
                    width: 70,
                    child: LinearProgressIndicator(
                      value: (currentProgress / def.targetCount!).clamp(0.0, 1.0),
                      backgroundColor: isDark ? const Color(0xFF2E2E3E) : const Color(0xFFF1ECE6),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFB0AAA0)),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${currentProgress.clamp(0, def.targetCount!)}/${def.targetCount}',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFB0AAA0),
                  ),
                ),
              ],
            )
          else
            Text(
              'закрыто',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFB0AAA0),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Animation Utility ────────────────────────────────────────────────────────

class _FadeInSlide extends StatelessWidget {
  final Widget child;
  final int index;
  final AnimationController controller;

  const _FadeInSlide({
    required this.child,
    required this.index,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.04).clamp(0.0, 0.85);
    final end = (start + 0.15).clamp(0.0, 1.0);
    
    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(animation),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.12),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
