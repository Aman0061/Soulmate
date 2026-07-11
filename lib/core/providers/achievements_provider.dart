import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase_service.dart';
import '../services/achievement_service.dart';
import 'auth_provider.dart';
import 'moments_provider.dart';

// Provider for Achievement Service
final achievementServiceProvider = Provider<AchievementService>((ref) {
  final supabase = ref.watch(supabaseServiceProvider);
  return AchievementService(supabase);
});

// Achievements state: Map of key -> { id, unlocked_at, seen }
class AchievementsNotifier extends AsyncNotifier<Map<String, Map<String, dynamic>>> {
  @override
  Future<Map<String, Map<String, dynamic>>> build() async {
    final authState = ref.watch(authProvider);
    final couple = authState.couple;
    if (couple == null) {
      return {};
    }

    final supabase = ref.watch(supabaseServiceProvider);
    
    // Fetch achievements from Supabase
    final res = await supabase.client
        .from('achievements')
        .select('*')
        .eq('couple_id', couple.id);

    final data = res as List;
    final Map<String, Map<String, dynamic>> stateMap = {};
    for (final row in data) {
      stateMap[row['achievement_key'] as String] = {
        'id': row['id'] as String,
        'unlocked_at': DateTime.parse(row['unlocked_at'] as String),
        'seen': row['seen'] as bool,
      };
    }

    // Set up a listener on moments provider to run evaluation automatically on moment additions
    ref.listen(momentsProvider, (prev, next) {
      if (!next.isLoading && next.error == null && prev?.moments.length != next.moments.length) {
        checkAndUnlock();
      }
    });

    return stateMap;
  }

  /// Run criteria checks and unlock any new achievements.
  /// Returns a list of newly unlocked keys.
  Future<List<String>> checkAndUnlock() async {
    final couple = ref.read(authProvider).couple;
    if (couple == null) return [];

    final service = ref.read(achievementServiceProvider);
    final newlyUnlocked = await service.checkAndUnlockAchievements(couple.id);

    if (newlyUnlocked.isNotEmpty) {
      // Re-trigger build to load newly inserted achievements from Supabase
      ref.invalidateSelf();
      await future;
    }

    return newlyUnlocked;
  }

  /// Marks an achievement as seen (updates seen = true).
  Future<void> markAsSeen(String achievementKey) async {
    final couple = ref.read(authProvider).couple;
    if (couple == null) return;

    final current = state.value ?? {};
    if (!current.containsKey(achievementKey)) return;

    final supabase = ref.read(supabaseServiceProvider);
    try {
      await supabase.client
          .from('achievements')
          .update({'seen': true})
          .eq('couple_id', couple.id)
          .eq('achievement_key', achievementKey);

      // Update local state
      final updated = Map<String, Map<String, dynamic>>.from(current);
      updated[achievementKey] = {
        ...updated[achievementKey]!,
        'seen': true,
      };
      state = AsyncValue.data(updated);
    } catch (e) {
      debugPrint('Error marking achievement as seen: $e');
    }
  }
}

final achievementsProvider = AsyncNotifierProvider<AchievementsNotifier, Map<String, Map<String, dynamic>>>(() {
  return AchievementsNotifier();
});
