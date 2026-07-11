import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class CapsulesState {
  static const Object _sentinel = Object();

  final bool isLoading;
  final List<TimeCapsuleModel> capsules;
  final String? error;

  CapsulesState({
    this.isLoading = false,
    this.capsules = const [],
    this.error,
  });

  CapsulesState copyWith({
    bool? isLoading,
    List<TimeCapsuleModel>? capsules,
    Object? error = _sentinel,
  }) {
    return CapsulesState(
      isLoading: isLoading ?? this.isLoading,
      capsules: capsules ?? this.capsules,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class CapsulesNotifier extends StateNotifier<CapsulesState> {
  final SupabaseService _supabaseService;
  final Ref _ref;

  CapsulesNotifier(this._supabaseService, this._ref) : super(CapsulesState()) {
    fetchCapsules();

    // Listen for auth changes to re-fetch or clear capsules
    _ref.listen(authProvider, (prev, next) {
      if (next.couple?.id != prev?.couple?.id) {
        fetchCapsules();
      }
    });
  }

  Future<void> fetchCapsules() async {
    final coupleId = _ref.read(authProvider).couple?.id;
    if (coupleId == null) {
      state = CapsulesState(capsules: const []);
      return;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _supabaseService.fetchTimeCapsules(coupleId);
      state = CapsulesState(isLoading: false, capsules: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> createCapsule(String message, DateTime opensAt) async {
    final authState = _ref.read(authProvider);
    final coupleId = authState.couple?.id;
    final authorId = authState.user?.id;
    if (coupleId == null || authorId == null) {
      state = state.copyWith(error: 'Не авторизован или пара не создана');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final newCapsule = await _supabaseService.createTimeCapsule(
        coupleId: coupleId,
        authorId: authorId,
        message: message,
        opensAt: opensAt,
      );
      state = state.copyWith(
        isLoading: false,
        capsules: [newCapsule, ...state.capsules],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final capsulesProvider = StateNotifierProvider<CapsulesNotifier, CapsulesState>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return CapsulesNotifier(supabaseService, ref);
});
