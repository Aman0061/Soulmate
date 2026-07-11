import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../models/achievement_model.dart';
import 'supabase_service.dart';

class AchievementService {
  final SupabaseService _supabaseService;

  AchievementService(this._supabaseService);

  /// Checks all achievement conditions and unlocks new ones in Supabase.
  /// Returns a list of newly unlocked achievement keys.
  Future<List<String>> checkAndUnlockAchievements(String coupleId) async {
    try {
      // 1. Fetch current achievements
      final unlockedRes = await _supabaseService.client
          .from('achievements')
          .select('achievement_key')
          .eq('couple_id', coupleId);

      final Set<String> unlockedKeys = (unlockedRes as List)
          .map((row) => row['achievement_key'] as String)
          .toSet();

      // 2. Fetch remaining required data. Deliberately fetches the couple's
      // *entire* moments history (not the feed's paginated page) -- count
      // and streak achievements (moments_100, streak_365, cities_5, ...)
      // need the full picture to be accurate. This runs only when the
      // moments count actually changes (see achievements_provider.dart),
      // not on every rebuild.
      final moments = await _supabaseService.fetchMoments(coupleId, limit: 5000);

      final wishlistRes = await _supabaseService.client
          .from('wishlist')
          .select('id')
          .eq('couple_id', coupleId);
      final wishlistCount = (wishlistRes as List).length;

      final capsuleRes = await _supabaseService.client
          .from('time_capsules')
          .select('id')
          .eq('couple_id', coupleId);
      final capsuleCount = (capsuleRes as List).length;

      final couple = await _supabaseService.fetchCurrentCouple();
      if (couple == null) return [];

      final startedAt = couple.startedAt;
      final daysTogether = DateTime.now().difference(startedAt).inDays;

      // 3. Compute stats
      final maxStreak = _calculateRecordStreak(moments);
      final uniquePlacesCount = moments
          .map((m) => m.locationName)
          .where((l) => l != null && l.trim().isNotEmpty)
          .toSet()
          .length;
      final citiesCount = _extractCitiesCount(moments);
      final momentsWithDescCount = moments
          .where((m) => m.description.trim().isNotEmpty)
          .length;

      // 4. Evaluate non-legendary achievements
      final Set<String> newUnlockedKeys = Set.from(unlockedKeys);
      final List<String> newlyUnlockedThisSession = [];

      for (final def in AchievementDefinition.allAchievements) {
        if (def.category == 'legendary' || newUnlockedKeys.contains(def.key)) {
          continue;
        }

        bool shouldUnlock = false;
        switch (def.key) {
          // ПЕРВЫЕ ШАГИ
          case 'first_match':
            shouldUnlock = couple.status == CoupleStatus.active;
            break;
          case 'first_moment':
            shouldUnlock = moments.isNotEmpty;
            break;
          case 'first_wishlist':
            shouldUnlock = wishlistCount > 0;
            break;
          case 'first_capsule':
            shouldUnlock = capsuleCount > 0;
            break;

          // МОМЕНТЫ
          case 'moments_10':
            shouldUnlock = moments.length >= 10;
            break;
          case 'moments_50':
            shouldUnlock = moments.length >= 50;
            break;
          case 'moments_100':
            shouldUnlock = moments.length >= 100;
            break;
          case 'moments_365':
            shouldUnlock = moments.length >= 365;
            break;

          // СТРИКИ
          case 'streak_3':
            shouldUnlock = maxStreak >= 3;
            break;
          case 'streak_7':
            shouldUnlock = maxStreak >= 7;
            break;
          case 'streak_30':
            shouldUnlock = maxStreak >= 30;
            break;
          case 'streak_100':
            shouldUnlock = maxStreak >= 100;
            break;

          // ГЕОГРАФИЯ
          case 'places_5':
            shouldUnlock = uniquePlacesCount >= 5;
            break;
          case 'cities_3':
            shouldUnlock = citiesCount >= 3;
            break;
          case 'cities_5':
            shouldUnlock = citiesCount >= 5;
            break;

          // ВРЕМЯ ВМЕСТЕ
          case 'days_30':
            shouldUnlock = daysTogether >= 30;
            break;
          case 'days_180':
            shouldUnlock = daysTogether >= 180;
            break;
          case 'days_365':
            shouldUnlock = daysTogether >= 365;
            break;
          case 'days_730':
            shouldUnlock = daysTogether >= 730;
            break;

          // РОМАНТИЧЕСКИЕ
          case 'valentines_day':
            shouldUnlock = moments.any((m) {
              final local = m.createdAt.toLocal();
              return local.month == 2 && local.day == 14;
            });
            break;
          case 'new_year':
            shouldUnlock = moments.any((m) {
              final local = m.createdAt.toLocal();
              return local.month == 12 && local.day == 31;
            });
            break;
          case 'early_bird':
            shouldUnlock = moments.any((m) => m.createdAt.toLocal().hour < 8);
            break;
          case 'night_owl':
            shouldUnlock = moments.any((m) {
              final hr = m.createdAt.toLocal().hour;
              return hr >= 0 && hr < 4;
            });
            break;
          case 'anniversary_moment':
            shouldUnlock = moments.any((m) {
              final local = m.createdAt.toLocal();
              return local.month == startedAt.month && local.day == startedAt.day;
            });
            break;
        }

        if (shouldUnlock) {
          newUnlockedKeys.add(def.key);
          newlyUnlockedThisSession.add(def.key);
        }
      }

      // 5. Evaluate legendary achievements
      for (final def in AchievementDefinition.allAchievements) {
        if (def.category != 'legendary' || newUnlockedKeys.contains(def.key)) {
          continue;
        }

        bool shouldUnlock = false;
        switch (def.key) {
          case 'all_basics':
            // Check if all non-legendary achievements are now unlocked
            bool basicsDone = true;
            for (final checkDef in AchievementDefinition.allAchievements) {
              if (checkDef.category != 'legendary' && !newUnlockedKeys.contains(checkDef.key)) {
                basicsDone = false;
                break;
              }
            }
            shouldUnlock = basicsDone;
            break;
          case 'streak_365':
            shouldUnlock = maxStreak >= 365;
            break;
          case 'moments_with_description':
            shouldUnlock = momentsWithDescCount >= 50;
            break;
        }

        if (shouldUnlock) {
          newUnlockedKeys.add(def.key);
          newlyUnlockedThisSession.add(def.key);
        }
      }

      // 6. Save newly unlocked to Supabase
      if (newlyUnlockedThisSession.isNotEmpty) {
        final List<Map<String, dynamic>> toInsert = newlyUnlockedThisSession.map((key) => {
          'couple_id': coupleId,
          'achievement_key': key,
          'unlocked_at': DateTime.now().toUtc().toIso8601String(),
          'seen': false,
        }).toList();

        await _supabaseService.client.from('achievements').insert(toInsert);
      }

      return newlyUnlockedThisSession;
    } catch (e) {
      // Return empty list on failure, print/log the error
      debugPrint('Error checking achievements: $e');
      return [];
    }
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

  static const Set<String> _knownCountries = {
    'россия', 'russia', 'франция', 'france', 'сша', 'usa',
    'германия', 'germany', 'казахстан', 'kazakhstan', 'украина', 'ukraine',
  };

  /// Estimates the number of distinct cities visited from free-text
  /// `locationName` values. Only trusts comma-separated "City, Country"
  /// style input -- a single free-text segment (e.g. a venue name like
  /// "Coffee House") isn't reliably a city, and counting it as one would
  /// inflate the cities_3/cities_5 achievements. There's no geocoding in
  /// this app, so this remains a best-effort heuristic, not a precise count.
  int _extractCitiesCount(List<MomentModel> moments) {
    final Set<String> cities = {};
    for (final moment in moments) {
      final loc = moment.locationName;
      if (loc == null || loc.trim().isEmpty) continue;

      final parts = loc.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
      if (parts.length < 2) continue;

      final last = parts.last;
      final lastIsCountry = _knownCountries.contains(last.toLowerCase());
      final cityCandidate = lastIsCountry ? parts[parts.length - 2] : last;
      if (cityCandidate.isNotEmpty) {
        cities.add(cityCandidate.toLowerCase());
      }
    }
    return cities.length;
  }
}
