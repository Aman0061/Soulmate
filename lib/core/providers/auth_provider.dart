import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';

class AuthState {
  static const Object _sentinel = Object();

  final bool isLoading;
  final UserModel? user;
  final CoupleModel? couple;
  final UserModel? partner;
  final String? error;

  AuthState({
    this.isLoading = false,
    this.user,
    this.couple,
    this.partner,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    UserModel? user,
    CoupleModel? couple,
    UserModel? partner,
    Object? error = _sentinel,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      couple: couple ?? this.couple,
      partner: partner ?? this.partner,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final SupabaseService _supabaseService;
  StreamSubscription<CoupleModel?>? _coupleSub;

  AuthNotifier(this._supabaseService) : super(AuthState(isLoading: true)) {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    if (!_supabaseService.isLoggedIn) {
      state = AuthState(isLoading: false);
      return;
    }

    try {
      // On a cold start, Supabase.initialize() restores the session from
      // disk unconditionally (via setInitialSession), without checking
      // whether the access token has expired -- the actual refresh runs
      // separately in the background, unawaited. If we don't wait for a
      // fresh token here, the very first authenticated request below can
      // 401 on a stale token, land in the catch block, and get treated as
      // "not logged in" even though the refresh token is perfectly valid.
      final session = _supabaseService.client.auth.currentSession;
      if (session != null && session.isExpired) {
        await _supabaseService.client.auth.refreshSession();
      }

      final userId = _supabaseService.currentUserId!;
      final user = await _supabaseService.fetchUserProfile(userId);
      final couple = await _supabaseService.fetchCurrentCouple();
      
      UserModel? partner;
      if (couple != null && couple.status == CoupleStatus.active) {
        final partnerId = couple.user1Id == userId ? couple.user2Id : couple.user1Id;
        if (partnerId != null) {
          partner = await _supabaseService.fetchUserProfile(partnerId);
        }
      }
      
      state = AuthState(
        isLoading: false,
        user: user,
        couple: couple,
        partner: partner,
      );

      _listenToCoupleChanges();
    } catch (e) {
      state = AuthState(isLoading: false, error: e.toString());
    }
  }

  void _listenToCoupleChanges() {
    _coupleSub?.cancel();
    _coupleSub = _supabaseService.coupleRealtimeStream().listen((couple) async {
      if (couple == null) return;
      
      if (couple.status == CoupleStatus.active && state.partner == null) {
        final userId = _supabaseService.currentUserId;
        final partnerId = couple.user1Id == userId ? couple.user2Id : couple.user1Id;
        if (partnerId != null) {
          try {
            final partner = await _supabaseService.fetchUserProfile(partnerId);
            state = state.copyWith(couple: couple, partner: partner);
          } catch (e) {
            // silent fail
          }
        }
      } else {
        state = state.copyWith(couple: couple);
      }
    });
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _supabaseService.login(email, password);
      final couple = await _supabaseService.fetchCurrentCouple();
      
      UserModel? partner;
      if (couple != null && couple.status == CoupleStatus.active) {
        final partnerId = couple.user1Id == user.id ? couple.user2Id : couple.user1Id;
        if (partnerId != null) {
          partner = await _supabaseService.fetchUserProfile(partnerId);
        }
      }

      state = AuthState(
        isLoading: false,
        user: user,
        couple: couple,
        partner: partner,
      );

      _listenToCoupleChanges();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> signUp(String email, String password, String name) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = await _supabaseService.signUp(email, password, name);
      state = AuthState(
        isLoading: false,
        user: user,
        couple: null,
        partner: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    _coupleSub?.cancel();
    _coupleSub = null;
    await _supabaseService.logout();
    state = AuthState();
  }

  Future<void> createCouple(DateTime startedAt) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final couple = await _supabaseService.createCouple(startedAt);
      state = state.copyWith(
        isLoading: false,
        couple: couple,
      );
      _listenToCoupleChanges();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> acceptInvite(String code) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final couple = await _supabaseService.acceptInvite(code);
      final partnerId = couple.user1Id;
      final partner = await _supabaseService.fetchUserProfile(partnerId);
      
      state = state.copyWith(
        isLoading: false,
        couple: couple,
        partner: partner,
      );
      _listenToCoupleChanges();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateMilestone(CoupleMilestone milestone) async {
    final coupleId = state.couple?.id;
    if (coupleId == null) return;
    try {
      final couple = await _supabaseService.updateMilestone(coupleId, milestone);
      state = state.copyWith(couple: couple);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateCoupleStartDate(DateTime date) async {
    final coupleId = state.couple?.id;
    if (coupleId == null) return;
    try {
      final couple = await _supabaseService.updateCoupleStartDate(coupleId, date);
      state = state.copyWith(couple: couple);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updateProfile({required String name, required String avatarUrl}) async {
    if (state.user == null) return;
    try {
      final user = await _supabaseService.updateProfile(name: name, avatarUrl: avatarUrl);
      state = state.copyWith(user: user);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  @override
  void dispose() {
    _coupleSub?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return AuthNotifier(supabaseService);
});
