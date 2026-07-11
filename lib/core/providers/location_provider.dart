import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

class LocationState {
  final LocationModel? myLocation;
  final LocationModel? partnerLocation;
  final bool isTracking;

  LocationState({
    this.myLocation,
    this.partnerLocation,
    this.isTracking = false,
  });

  LocationState copyWith({
    LocationModel? myLocation,
    LocationModel? partnerLocation,
    bool? isTracking,
  }) {
    return LocationState(
      myLocation: myLocation ?? this.myLocation,
      partnerLocation: partnerLocation ?? this.partnerLocation,
      isTracking: isTracking ?? this.isTracking,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  final SupabaseService _supabaseService;
  final Ref _ref;
  StreamSubscription<LocationModel>? _partnerSub;

  LocationNotifier(this._supabaseService, this._ref) : super(LocationState()) {
    _initLocations();

    // Listen to auth changes to start/stop tracking partner's location
    _ref.listen(authProvider, (prev, next) {
      if (next.partner != null && (prev?.partner?.id != next.partner?.id)) {
        _startPartnerTracking(next.partner!.id);
      } else if (next.partner == null) {
        _stopPartnerTracking();
      }
    });
  }

  Future<void> _initLocations() async {
    final auth = _ref.read(authProvider);
    final user = auth.user;
    final partner = auth.partner;

    LocationModel? myLoc;
    LocationModel? partnerLoc;

    if (user != null) {
      try {
        myLoc = await _supabaseService.fetchLocation(user.id);
      } catch (_) {}
    }
    if (partner != null) {
      try {
        partnerLoc = await _supabaseService.fetchLocation(partner.id);
      } catch (_) {}
    }

    state = LocationState(
      myLocation: myLoc,
      partnerLocation: partnerLoc,
    );

    if (partner != null) {
      _startPartnerTracking(partner.id);
    }
  }

  void _startPartnerTracking(String partnerId) {
    _partnerSub?.cancel();
    _partnerSub = _supabaseService.partnerLocationStream(partnerId).listen((loc) {
      state = state.copyWith(partnerLocation: loc);
    });
  }

  void _stopPartnerTracking() {
    _partnerSub?.cancel();
    _partnerSub = null;
    state = state.copyWith(partnerLocation: null);
  }

  Future<void> updateMyLocation(double lat, double lng, UserLocationStatus status) async {
    try {
      final updated = await _supabaseService.updateMyLocation(lat, lng, status);
      state = state.copyWith(myLocation: updated);
    } catch (_) {}
  }

  @override
  void dispose() {
    _partnerSub?.cancel();
    super.dispose();
  }
}

final locationProvider = StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return LocationNotifier(supabaseService, ref);
});
