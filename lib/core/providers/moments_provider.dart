import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class MomentsState {
  static const Object _sentinel = Object();

  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final List<MomentModel> moments;
  final String? error;

  MomentsState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.moments = const [],
    this.error,
  });

  MomentsState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    List<MomentModel>? moments,
    Object? error = _sentinel,
  }) {
    return MomentsState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      moments: moments ?? this.moments,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class MomentsNotifier extends StateNotifier<MomentsState> {
  final SupabaseService _supabaseService;
  final Ref _ref;

  // Guards against a manual loadMoreMoments()/loadAllMoments() call racing
  // with an in-flight fetchMoments() (e.g. the constructor's initial load)
  // and duplicating the same page.
  bool _isFetching = false;

  MomentsNotifier(this._supabaseService, this._ref) : super(MomentsState()) {
    fetchMoments();

    // Listen for auth changes to re-fetch or clear moments
    _ref.listen(authProvider, (prev, next) {
      if (next.couple?.id != prev?.couple?.id) {
        fetchMoments();
      }
    });
  }

  Future<void> fetchMoments() async {
    final coupleId = _ref.read(authProvider).couple?.id;
    if (coupleId == null) {
      state = MomentsState(moments: const []);
      return;
    }
    if (_isFetching) return;
    _isFetching = true;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _supabaseService.fetchMoments(coupleId);
      state = MomentsState(
        isLoading: false,
        moments: list,
        hasMore: list.length == SupabaseService.momentsPageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    } finally {
      _isFetching = false;
    }
  }

  Future<void> loadMoreMoments() async {
    if (_isFetching || state.isLoadingMore || !state.hasMore) return;
    final coupleId = _ref.read(authProvider).couple?.id;
    if (coupleId == null) return;

    _isFetching = true;
    state = state.copyWith(isLoadingMore: true);
    try {
      final nextPage = await _supabaseService.fetchMoments(coupleId, offset: state.moments.length);
      state = state.copyWith(
        isLoadingMore: false,
        moments: [...state.moments, ...nextPage],
        hasMore: nextPage.length == SupabaseService.momentsPageSize,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    } finally {
      _isFetching = false;
    }
  }

  /// Loads every remaining page. Used by the map screen, which needs the
  /// full geo-tagged history to plot markers/clusters correctly (unlike the
  /// feed, which pages incrementally as the user scrolls).
  Future<void> loadAllMoments() async {
    const maxPages = 50; // safety bound: 50 * pageSize moments
    var pages = 0;
    while (state.hasMore && pages < maxPages) {
      if (_isFetching) {
        await Future.delayed(const Duration(milliseconds: 50));
        continue;
      }
      await loadMoreMoments();
      pages++;
    }
  }

  Future<void> addMoment({
    required List<String> photoUrls,
    required String description,
    double? lat,
    double? lng,
    String? locationName,
  }) async {
    final authState = _ref.read(authProvider);
    final coupleId = authState.couple?.id;
    final authorId = authState.user?.id;
    if (coupleId == null || authorId == null) {
      state = state.copyWith(error: 'Не авторизован или пара не создана');
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final newMoment = await _supabaseService.addMoment(
        coupleId: coupleId,
        authorId: authorId,
        photoPathsOrUrls: photoUrls,
        description: description,
        lat: lat,
        lng: lng,
        locationName: locationName,
      );
      state = state.copyWith(
        isLoading: false,
        moments: [newMoment, ...state.moments],
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<MomentModel> updateMoment({
    required String momentId,
    required String description,
    String? locationName,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final updated = await _supabaseService.updateMoment(
        momentId: momentId,
        description: description,
        locationName: locationName,
      );
      
      final newList = state.moments.map((m) {
        if (m.id == momentId) return updated;
        return m;
      }).toList();
      
      state = state.copyWith(isLoading: false, moments: newList);
      return updated;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> removeMoment(String momentId) async {
    final previousMoments = state.moments;
    state = state.copyWith(
      moments: state.moments.where((m) => m.id != momentId).toList(),
    );
    try {
      await _supabaseService.deleteMoment(momentId);
    } catch (e) {
      state = state.copyWith(moments: previousMoments, error: e.toString());
      rethrow;
    }
  }
}

final momentsProvider = StateNotifierProvider<MomentsNotifier, MomentsState>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return MomentsNotifier(supabaseService, ref);
});
