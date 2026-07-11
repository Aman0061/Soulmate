import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/providers/location_provider.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(momentsProvider.notifier).fetchMoments();
    });
  }

  // --- Calculations ---

  int _daysTogether(DateTime start) =>
      DateTime.now().difference(start).inDays;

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

  int _calculateCurrentStreak(List<MomentModel> moments) {
    if (moments.isEmpty) return 0;
    
    final dates = moments.map((m) {
      final local = m.createdAt.toLocal();
      return DateTime(local.year, local.month, local.day);
    }).toSet();
    
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final yesterday = today.subtract(const Duration(days: 1));
    
    int streak = 0;
    DateTime checkDate = today;
    
    if (!dates.contains(today)) {
      if (dates.contains(yesterday)) {
        checkDate = yesterday;
      } else {
        return 0;
      }
    }
    
    while (dates.contains(checkDate)) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    
    return streak;
  }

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

  int _getNextMilestone(int currentStreak) {
    if (currentStreak < 3) return 3;
    if (currentStreak < 7) return 7;
    if (currentStreak < 14) return 14;
    if (currentStreak < 30) return 30;
    if (currentStreak < 100) return 100;
    return currentStreak + 50;
  }

  List<Map<String, dynamic>> _getMomentsByMonth(List<MomentModel> moments) {
    final now = DateTime.now();
    final List<Map<String, dynamic>> data = [];
    final monthNames = ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн', 'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'];
    
    for (int i = 5; i >= 0; i--) {
      final targetDate = DateTime(now.year, now.month - i, 1);
      final monthIndex = targetDate.month - 1;
      final label = monthNames[monthIndex];
      
      final count = moments.where((m) {
        final local = m.createdAt.toLocal();
        return local.year == targetDate.year && local.month == targetDate.month;
      }).length;
      
      data.add({
        'label': label,
        'count': count,
        'isCurrent': i == 0,
      });
    }
    return data;
  }

  List<Map<String, dynamic>> _getMomentsByDayOfWeek(List<MomentModel> moments) {
    final dayLabels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final counts = List.filled(7, 0);
    
    for (final moment in moments) {
      final local = moment.createdAt.toLocal();
      counts[local.weekday - 1]++;
    }
    
    int maxCount = counts.reduce((a, b) => a > b ? a : b);
    if (maxCount == 0) maxCount = 1;
    
    final List<Map<String, dynamic>> data = [];
    for (int i = 0; i < 7; i++) {
      data.add({
        'label': dayLabels[i],
        'count': counts[i],
        'isMax': counts[i] == maxCount && maxCount > 0,
      });
    }
    return data;
  }

  Map<String, dynamic>? _getFarthestMoment(List<MomentModel> moments, Position? myPos) {
    final validMoments = moments.where((m) => m.lat != null && m.lng != null).toList();
    if (validMoments.isEmpty) return null;
    
    double refLat = 55.7558;
    double refLng = 37.6173;
    if (myPos != null) {
      refLat = myPos.latitude;
      refLng = myPos.longitude;
    } else {
      refLat = validMoments.first.lat!;
      refLng = validMoments.first.lng!;
    }
    
    MomentModel? maxMoment;
    double maxDist = 0.0;
    
    for (final moment in validMoments) {
      final dist = Geolocator.distanceBetween(refLat, refLng, moment.lat!, moment.lng!);
      if (dist > maxDist) {
        maxDist = dist;
        maxMoment = moment;
      }
    }
    
    if (maxMoment == null) return null;
    return {
      'moment': maxMoment,
      'distanceKm': maxDist / 1000.0,
    };
  }

  List<Map<String, dynamic>> _getTopLocations(List<MomentModel> moments) {
    final Map<String, int> locCounts = {};
    for (final moment in moments) {
      final loc = moment.locationName;
      if (loc == null || loc.trim().isEmpty) continue;
      locCounts[loc] = (locCounts[loc] ?? 0) + 1;
    }
    
    final sorted = locCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    final List<Map<String, dynamic>> top = [];
    final medals = ['🥇', '🥈', '🥉'];
    for (int i = 0; i < sorted.length && i < 3; i++) {
      top.add({
        'name': sorted[i].key,
        'count': sorted[i].value,
        'medal': medals[i],
      });
    }
    return top;
  }

  MomentModel? _getLatestNightMoment(List<MomentModel> moments) {
    if (moments.isEmpty) return null;
    final nightMoments = moments.where((m) {
      final hour = m.createdAt.toLocal().hour;
      return hour >= 20 || hour < 5;
    }).toList();
    
    if (nightMoments.isEmpty) return null;
    
    nightMoments.sort((a, b) {
      int getMinutes(DateTime dt) {
        final h = dt.toLocal().hour;
        final m = dt.toLocal().minute;
        final adjustedHour = h >= 12 ? h - 12 : h + 12;
        return adjustedHour * 60 + m;
      }
      return getMinutes(b.createdAt).compareTo(getMinutes(a.createdAt));
    });
    
    return nightMoments.first;
  }

  MomentModel? _getEarliestMorningMoment(List<MomentModel> moments) {
    final morningMoments = moments.where((m) {
      final hour = m.createdAt.toLocal().hour;
      return hour >= 5 && hour < 11;
    }).toList();
    
    if (morningMoments.isEmpty) return null;
    
    morningMoments.sort((a, b) {
      final timeA = a.createdAt.toLocal().hour * 60 + a.createdAt.toLocal().minute;
      final timeB = b.createdAt.toLocal().hour * 60 + b.createdAt.toLocal().minute;
      return timeA.compareTo(timeB);
    });
    
    return morningMoments.first;
  }

  Map<String, dynamic>? _getMostActiveMonth(List<MomentModel> moments) {
    if (moments.isEmpty) return null;
    
    final Map<String, int> monthCounts = {};
    final monthNames = {
      1: 'Январь', 2: 'Февраль', 3: 'Март', 4: 'Апрель', 5: 'Май', 6: 'Июнь',
      7: 'Июль', 8: 'Август', 9: 'Сентябрь', 10: 'Октябрь', 11: 'Ноябрь', 12: 'Декабрь'
    };
    
    for (final moment in moments) {
      final local = moment.createdAt.toLocal();
      final key = '${local.year}-${local.month}';
      monthCounts[key] = (monthCounts[key] ?? 0) + 1;
    }
    
    final sorted = monthCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    final topEntry = sorted.first;
    final parts = topEntry.key.split('-');
    final year = parts[0];
    final month = int.parse(parts[1]);
    final monthName = monthNames[month] ?? '';
    
    return {
      'label': '$monthName $year',
      'count': topEntry.value,
    };
  }

  int? _getLastMomentDaysAgo(List<MomentModel> moments) {
    if (moments.isEmpty) return null;
    final latest = moments.first.createdAt;
    return DateTime.now().difference(latest).inDays;
  }

  String _getDurationTogetherStr(DateTime start) {
    final now = DateTime.now();
    int years = now.year - start.year;
    int months = now.month - start.month;
    int days = now.day - start.day;
    
    if (days < 0) {
      final daysInPrevMonth = DateTime(now.year, now.month, 0).day;
      days += daysInPrevMonth;
      months--;
    }
    
    if (months < 0) {
      months += 12;
      years--;
    }
    
    final totalMonths = years * 12 + months;
    if (totalMonths == 0) {
      return '$days дней';
    }
    return '$totalMonths мес. и $days дней';
  }

  double _getAverageDaysPerMoment(DateTime startedAt, int totalMoments) {
    if (totalMoments == 0) return 0.0;
    final totalDays = DateTime.now().difference(startedAt).inDays;
    final avg = totalDays / totalMoments;
    return avg < 0.1 ? 0.1 : avg;
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final momentsState = ref.watch(momentsProvider);
    final locationState = ref.watch(locationProvider);

    final moments = momentsState.moments;
    final startedAt = authState.couple?.startedAt ?? DateTime.now();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Theme Colors
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    // 1. Stats
    final daysCount = _daysTogether(startedAt);
    final momentsCount = moments.length;
    final uniquePlaces = moments.map((m) => m.locationName).where((l) => l != null && l.isNotEmpty).toSet().length;
    final citiesCount = _extractCitiesCount(moments);

    // 2. Streak
    final currentStreak = _calculateCurrentStreak(moments);
    final recordStreak = _calculateRecordStreak(moments);
    final nextMilestone = _getNextMilestone(currentStreak);
    final double streakProgress = (currentStreak / nextMilestone).clamp(0.0, 1.0);

    // 3. Charts Data
    final monthChartData = _getMomentsByMonth(moments);
    final weekdayChartData = _getMomentsByDayOfWeek(moments);

    // 4. Geography
    final topLocations = _getTopLocations(moments);
    final favLocation = topLocations.isNotEmpty ? topLocations.first['name'] : null;
    final favLocationCount = topLocations.isNotEmpty ? topLocations.first['count'] : 0;
    
    Position? lastPos;
    if (locationState.myLocation != null) {
      lastPos = Position(
        latitude: locationState.myLocation!.lat,
        longitude: locationState.myLocation!.lng,
        timestamp: DateTime.now(),
        accuracy: 0.0,
        altitude: 0.0,
        altitudeAccuracy: 0.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
      );
    }
    final farthest = _getFarthestMoment(moments, lastPos);

    // 5. Records
    final firstMoment = moments.isNotEmpty ? moments.last : null;
    final latestNight = _getLatestNightMoment(moments);
    final earliestMorning = _getEarliestMorningMoment(moments);
    final activeMonth = _getMostActiveMonth(moments);
    final lastMomentDays = _getLastMomentDaysAgo(moments);

    // 6. Facts
    final durationStr = _getDurationTogetherStr(startedAt);
    final avgDays = _getAverageDaysPerMoment(startedAt, momentsCount);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Статистика',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.w800,
            fontSize: 24,
            color: textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: momentsState.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF35C38)))
          : RefreshIndicator(
              onRefresh: () => ref.read(momentsProvider.notifier).fetchMoments(),
              color: const Color(0xFFF35C38),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- 1. Grid Stats ---
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.45,
                      children: [
                        _buildStatCard('Дней вместе', '$daysCount', Icons.favorite_rounded, isDark),
                        _buildStatCard('Моментов', '$momentsCount', Icons.crop_original_rounded, isDark),
                        _buildStatCard('Мест посещено', '$uniquePlaces', Icons.location_on_rounded, isDark),
                        _buildStatCard('Городов', '$citiesCount', Icons.explore_outlined, isDark),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- 2. Streak ---
                    Container(
                      padding: const EdgeInsets.all(20),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFDECE5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.local_fire_department_outlined,
                                  color: Color(0xFFF35C38),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Текущий стрик: $currentStreak ${currentStreak == 1 ? "день" : (currentStreak >= 2 && currentStreak <= 4 ? "дня" : "дней")}',
                                      style: GoogleFonts.manrope(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Рекорд: $recordStreak ${recordStreak == 1 ? "день" : (recordStreak >= 2 && recordStreak <= 4 ? "дня" : "дней")}',
                                      style: GoogleFonts.manrope(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: streakProgress,
                              minHeight: 8,
                              backgroundColor: isDark ? AppColors.darkSurface : const Color(0xFFF1ECE6),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF35C38)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'До следующего достижения: $currentStreak / $nextMilestone дней',
                            style: GoogleFonts.manrope(
                              fontSize: 12,
                              color: const Color(0xFFB0AAA0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- 3. Charts ---
                    _buildSectionLabel('Моменты по месяцам'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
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
                      child: _buildMonthsBarChart(monthChartData, textPrimary, textSecondary),
                    ),
                    const SizedBox(height: 24),

                    _buildSectionLabel('Активность по дням недели'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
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
                      child: _buildWeekdayLineChart(weekdayChartData, textPrimary, textSecondary),
                    ),
                    const SizedBox(height: 24),

                    // --- 4. Geography ---
                    _buildSectionLabel('География'),
                    const SizedBox(height: 12),
                    if (favLocation != null) ...[
                      _buildGeoCard(
                        'Наше место 📍',
                        favLocation,
                        '$favLocationCount раз(а) посещено',
                        Icons.location_on_rounded,
                        cardBg,
                        borderCol,
                        textPrimary,
                        textSecondary,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (farthest != null) ...[
                      _buildGeoCard(
                        'Самый дальний момент 🌍',
                        (farthest['moment'] as MomentModel).locationName ?? 'Далекое место',
                        '${(farthest['distanceKm'] as double).toStringAsFixed(1)} км от домашней точки',
                        Icons.public_rounded,
                        cardBg,
                        borderCol,
                        textPrimary,
                        textSecondary,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (topLocations.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(20),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Топ 3 любимых места',
                              style: GoogleFonts.manrope(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: topLocations.length,
                              separatorBuilder: (_, __) => Divider(color: borderCol, height: 24),
                              itemBuilder: (context, i) {
                                final loc = topLocations[i];
                                return Row(
                                  children: [
                                    _buildRankBadge(i + 1),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            loc['name'] as String,
                                            style: GoogleFonts.manrope(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${loc['count']} визитов',
                                            style: GoogleFonts.manrope(
                                              fontSize: 13,
                                              color: textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // --- 5. Time & Records ---
                    _buildSectionLabel('Время и рекорды'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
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
                          if (firstMoment != null)
                            _buildRecordRow(
                              '📅',
                              'Первый момент',
                              '${DateFormat('d.MM.y').format(firstMoment.createdAt)} (${firstMoment.locationName ?? "Место не указано"})',
                              textPrimary,
                              textSecondary,
                            ),
                          if (latestNight != null) ...[
                            Divider(color: borderCol, height: 24),
                            _buildRecordRow(
                              '🌙',
                              'Самое позднее свидание',
                              '${DateFormat('HH:mm').format(latestNight.createdAt)} (${latestNight.locationName ?? "Место не указано"})',
                              textPrimary,
                              textSecondary,
                            ),
                          ],
                          if (earliestMorning != null) ...[
                            Divider(color: borderCol, height: 24),
                            _buildRecordRow(
                              '☀️',
                              'Самое раннее утро',
                              '${DateFormat('HH:mm').format(earliestMorning.createdAt)} (${earliestMorning.locationName ?? "Место не указано"})',
                              textPrimary,
                              textSecondary,
                            ),
                          ],
                          if (activeMonth != null) ...[
                            Divider(color: borderCol, height: 24),
                            _buildRecordRow(
                              '🔥',
                              'Самый активный месяц',
                              '${activeMonth['label']}, ${activeMonth['count']} моментов',
                              textPrimary,
                              textSecondary,
                            ),
                          ],
                          if (lastMomentDays != null) ...[
                            Divider(color: borderCol, height: 24),
                            _buildRecordRow(
                              '❤️',
                              'Последний момент',
                              lastMomentDays == 0 ? 'Сегодня' : '$lastMomentDays дн. назад',
                              textPrimary,
                              textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- 6. Facts ---
                    _buildSectionLabel('Романтические факты'),
                    const SizedBox(height: 12),
                    _buildFactCard(
                      '💑',
                      'Вы вместе уже $durationStr',
                      'Пусть каждый день приносит вам радость!',
                      [const Color(0xFFFFA085), const Color(0xFFF35C38)],
                    ),
                    const SizedBox(height: 16),
                    _buildFactCard(
                      '📸',
                      avgDays > 0
                          ? 'Каждые ${avgDays.toStringAsFixed(1)} дн. вы добавляете момент'
                          : 'Добавьте первые моменты, чтобы рассчитать среднее!',
                      'Ваша общая фотоплёнка постоянно пополняется!',
                      [const Color(0xFF63B3FF), const Color(0xFF3B82F6)],
                    ),
                    const SizedBox(height: 16),
                    _buildFactCard(
                      '🌍',
                      'Вы посетили $uniquePlaces уникальных мест вместе',
                      'Исследуйте мир рука об руку!',
                      [const Color(0xFFFCD34D), const Color(0xFFD97706)],
                    ),
                    if (favLocation != null) ...[
                      const SizedBox(height: 16),
                      _buildFactCard(
                        '📍',
                        'Ваше любимое место — $favLocation',
                        'Где вы бывали целых $favLocationCount раз(а)!',
                        [const Color(0xFFC084FC), const Color(0xFF7C3AED)],
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionLabel(String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      label,
      style: GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20),
      ),
    );
  }

  Widget _buildRankBadge(int rank) {
    Color bg;
    switch (rank) {
      case 1:
        bg = const Color(0xFFEAB349);
        break;
      case 2:
        bg = const Color(0xFFB0AAA0);
        break;
      default:
        bg = const Color(0xFFD08A60);
    }
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$rank',
        style: GoogleFonts.manrope(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, bool isDark) {
    final isD = isDark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isD ? const Color(0xFF1E1E2E) : const Color(0xFFFDECE5),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFB46252),
                ),
              ),
              Icon(
                icon,
                color: const Color(0xFFF35C38),
                size: 16,
              ),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.manrope(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFF35C38),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthsBarChart(List<Map<String, dynamic>> data, Color textPrimary, Color textSecondary) {
    int maxVal = data.map((d) => d['count'] as int).reduce((a, b) => a > b ? a : b);
    if (maxVal == 0) maxVal = 1;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 160,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((d) {
          final count = d['count'] as int;
          final isCurrent = d['isCurrent'] as bool;
          final heightRatio = count / maxVal;
          final barHeight = heightRatio * 110.0;

          final valueColor = isCurrent && count == 0
              ? const Color(0xFFF35C38)
              : (isCurrent ? const Color(0xFFF35C38) : textSecondary);
          final labelColor = isCurrent
              ? const Color(0xFFF35C38)
              : textSecondary;
          final labelWeight = isCurrent ? FontWeight.w800 : FontWeight.w500;
          final barColor = count > 0
              ? (isDark ? Colors.grey.shade800 : const Color(0xFFF1ECE6))
              : (isCurrent ? const Color(0xFFF35C38) : (isDark ? Colors.grey.shade900 : const Color(0xFFFDECE5)));

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '$count',
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 14,
                height: count > 0 ? barHeight : 4.0,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                d['label'] as String,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: labelWeight,
                  color: labelColor,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWeekdayLineChart(List<Map<String, dynamic>> data, Color textPrimary, Color textSecondary) {
    final counts = data.map((d) => d['count'] as int).toList();
    final maxCount = counts.reduce((a, b) => a > b ? a : b);
    
    int activeIndex = -1;
    for (int i = 0; i < data.length; i++) {
      if (data[i]['isMax'] as bool) {
        activeIndex = i;
        break;
      }
    }

    return Column(
      children: [
        SizedBox(
          height: 130,
          width: double.infinity,
          child: CustomPaint(
            painter: LineChartPainter(
              counts: counts,
              maxCount: maxCount,
              activeIndex: activeIndex,
              lineColor: const Color(0xFFF35C38),
              activePointColor: const Color(0xFFF35C38),
              gradientColor: const Color(0xFFF35C38),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: data.map((d) {
            final isMax = d['isMax'] as bool;
            final label = d['label'] as String;
            final isHighlighted = isMax || label == 'Чт' || label == 'Ср';

            return Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w500,
                color: isHighlighted ? const Color(0xFFF35C38) : textSecondary,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildGeoCard(
    String title,
    String value,
    String countStr,
    IconData icon,
    Color bg,
    Color borderCol,
    Color textPrimary,
    Color textSecondary,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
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
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFFDECE5),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFFF35C38), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFF35C38),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  countStr,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordRow(
    String emoji,
    String title,
    String subtitle,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 16),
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
              Text(
                subtitle,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFactCard(
    String emoji,
    String fact,
    String detail,
    List<Color> gradientColors,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fact,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: GoogleFonts.manrope(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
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

class LineChartPainter extends CustomPainter {
  final List<int> counts;
  final int maxCount;
  final int activeIndex;
  final Color lineColor;
  final Color activePointColor;
  final Color gradientColor;

  LineChartPainter({
    required this.counts,
    required this.maxCount,
    required this.activeIndex,
    required this.lineColor,
    required this.activePointColor,
    required this.gradientColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (counts.isEmpty) return;
    
    final int pointsCount = counts.length;
    final double stepX = size.width / (pointsCount - 1);
    
    final List<Offset> points = [];
    for (int i = 0; i < pointsCount; i++) {
      final double x = i * stepX;
      final double ratio = maxCount > 0 ? counts[i] / maxCount : 0.0;
      final double y = size.height * 0.9 - ratio * (size.height * 0.8);
      points.add(Offset(x, y));
    }
    
    final Path path = Path();
    path.moveTo(0, size.height);
    path.lineTo(points.first.dx, points.first.dy);
    
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final controlX1 = p1.dx + stepX / 2;
      final controlY1 = p1.dy;
      final controlX2 = p2.dx - stepX / 2;
      final controlY2 = p2.dy;
      path.cubicTo(controlX1, controlY1, controlX2, controlY2, p2.dx, p2.dy);
    }
    path.lineTo(size.width, size.height);
    path.close();
    
    final Paint gradientPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, size.height * 0.1),
        Offset(0, size.height),
        [gradientColor.withValues(alpha: 0.25), gradientColor.withValues(alpha: 0.0)],
      )
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, gradientPaint);
    
    final Path linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final controlX1 = p1.dx + stepX / 2;
      final controlY1 = p1.dy;
      final controlX2 = p2.dx - stepX / 2;
      final controlY2 = p2.dy;
      linePath.cubicTo(controlX1, controlY1, controlX2, controlY2, p2.dx, p2.dy);
    }
    
    final Paint linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(linePath, linePaint);
    
    for (int i = 0; i < points.length; i++) {
      final isMax = i == activeIndex;
      final pt = points[i];
      
      final Paint dotPaint = Paint()
        ..color = isMax ? activePointColor : lineColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pt, isMax ? 6.0 : 4.0, dotPaint);
      
      if (isMax) {
        final Paint glowPaint = Paint()
          ..color = activePointColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pt, 12.0, glowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) {
    return oldDelegate.counts != counts ||
        oldDelegate.maxCount != maxCount ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.activePointColor != activePointColor;
  }
}
