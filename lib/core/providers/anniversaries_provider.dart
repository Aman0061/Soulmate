import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class AnniversaryItem {
  final String id;
  final String title;
  final String emoji;
  final DateTime date;
  final bool isSystem; // synthetic "started dating" entry, cannot be deleted

  const AnniversaryItem({
    required this.id,
    required this.title,
    required this.emoji,
    required this.date,
    this.isSystem = false,
  });
}

DateTime nextAnniversaryOccurrence(DateTime date) {
  final now = DateTime.now();
  var next = DateTime(now.year, date.month, date.day);
  if (next.isBefore(now)) next = DateTime(now.year + 1, date.month, date.day);
  return next;
}

int daysUntilAnniversary(DateTime date) {
  final next = nextAnniversaryOccurrence(date);
  return next.difference(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)).inDays;
}

class AnniversariesNotifier extends StateNotifier<List<AnniversaryItem>> {
  final SupabaseService _supabaseService;
  final Ref _ref;

  AnniversariesNotifier(this._supabaseService, this._ref) : super(const []) {
    fetchAnniversaries();

    // Listen to auth state to re-fetch/clear anniversaries
    _ref.listen(authProvider, (prev, next) {
      if (next.couple?.id != prev?.couple?.id) {
        fetchAnniversaries();
      }
    });
  }

  Future<void> fetchAnniversaries() async {
    final couple = _ref.read(authProvider).couple;
    if (couple == null) {
      state = const [];
      return;
    }

    try {
      final rows = await _supabaseService.fetchAnniversaries(couple.id);
      state = _sorted([
        AnniversaryItem(
          id: 'system_start',
          title: 'День знакомства',
          emoji: '💑',
          date: couple.startedAt,
          isSystem: true,
        ),
        ...rows.map((a) => AnniversaryItem(id: a.id, title: a.title, emoji: a.emoji, date: a.date)),
      ]);
    } catch (_) {}
  }

  Future<void> add(String title, String emoji, DateTime date) async {
    final couple = _ref.read(authProvider).couple;
    if (couple == null) return;

    try {
      final created = await _supabaseService.addAnniversary(
        coupleId: couple.id,
        title: title,
        emoji: emoji,
        date: date,
      );
      state = _sorted([
        ...state,
        AnniversaryItem(id: created.id, title: created.title, emoji: created.emoji, date: created.date),
      ]);
    } catch (_) {}
  }

  Future<void> remove(String id) async {
    final previous = state;
    final index = previous.indexWhere((a) => a.id == id);
    if (index == -1 || previous[index].isSystem) return;

    state = previous.where((a) => a.id != id).toList();
    try {
      await _supabaseService.deleteAnniversary(id);
    } catch (_) {
      state = previous;
    }
  }

  List<AnniversaryItem> _sorted(List<AnniversaryItem> items) {
    return [...items]..sort(
        (a, b) => nextAnniversaryOccurrence(a.date).compareTo(nextAnniversaryOccurrence(b.date)),
      );
  }
}

final anniversariesProvider = StateNotifierProvider<AnniversariesNotifier, List<AnniversaryItem>>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return AnniversariesNotifier(supabaseService, ref);
});
