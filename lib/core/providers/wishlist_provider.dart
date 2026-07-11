import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wish_item.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';

// ─── Wishlist Notifier ────────────────────────────────────────────────────────

class WishlistNotifier extends StateNotifier<List<WishItem>> {
  final SupabaseService _supabaseService;
  final Ref _ref;

  WishlistNotifier(this._supabaseService, this._ref) : super(const []) {
    fetchWishlist();

    // Listen to auth state to re-fetch/clear wishlist
    _ref.listen(authProvider, (prev, next) {
      if (next.couple?.id != prev?.couple?.id) {
        fetchWishlist();
      }
    });
  }

  Future<void> fetchWishlist() async {
    final authState = _ref.read(authProvider);
    final coupleId = authState.couple?.id;
    final currentUserId = authState.user?.id;
    final partnerAvatar = authState.partner?.avatarUrl;

    if (coupleId == null || currentUserId == null) {
      state = const [];
      return;
    }

    try {
      final list = await _supabaseService.fetchWishlist(coupleId, currentUserId, partnerAvatar);
      state = list;
    } catch (_) {}
  }

  Future<void> addWish(WishItem item) async {
    final authState = _ref.read(authProvider);
    final coupleId = authState.couple?.id;
    if (coupleId == null) return;

    try {
      final newItem = await _supabaseService.addWishItem(
        coupleId: coupleId,
        title: item.title,
        location: item.location,
        category: item.category,
      );
      state = [...state, newItem];
    } catch (_) {}
  }

  Future<void> toggleLike(String id) async {
    final item = state.firstWhere((w) => w.id == id);
    final newLike = !item.isLiked;
    
    // Optimistic update
    state = state.map((w) => w.id == id ? w.copyWith(isLiked: newLike) : w).toList();

    try {
      await _supabaseService.updateWishItem(id: id, isLiked: newLike);
    } catch (_) {
      // Rollback on failure
      state = state.map((w) => w.id == id ? w.copyWith(isLiked: !newLike) : w).toList();
    }
  }

  Future<void> toggleComplete(String id) async {
    final item = state.firstWhere((w) => w.id == id);
    final newCompleted = !item.isCompleted;

    // Optimistic update
    state = state.map((w) => w.id == id ? w.copyWith(isCompleted: newCompleted) : w).toList();

    try {
      await _supabaseService.updateWishItem(id: id, isCompleted: newCompleted);
    } catch (_) {
      // Rollback
      state = state.map((w) => w.id == id ? w.copyWith(isCompleted: !newCompleted) : w).toList();
    }
  }

  Future<void> editWish(
    String id,
    String title,
    String location,
    WishCategory category,
  ) async {
    // Optimistic update
    state = state.map((w) {
      if (w.id == id) {
        return w.copyWith(title: title, location: location, category: category);
      }
      return w;
    }).toList();

    try {
      await _supabaseService.updateWishItem(
        id: id,
        title: title,
        location: location,
        category: category,
      );
    } catch (_) {
      fetchWishlist();
    }
  }

  Future<void> removeWish(String id) async {
    final previousState = state;
    state = state.where((w) => w.id != id).toList();

    try {
      await _supabaseService.deleteWishItem(id);
    } catch (_) {
      state = previousState;
    }
  }
}

final wishlistProvider = StateNotifierProvider<WishlistNotifier, List<WishItem>>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return WishlistNotifier(supabaseService, ref);
});

// ─── Wish Categories Notifier ─────────────────────────────────────────────────

class WishCategoriesNotifier extends StateNotifier<List<WishCategory>> {
  WishCategoriesNotifier()
      : super([
          WishCategory.restaurants,
          WishCategory.travel,
          WishCategory.activities,
          WishCategory.other,
        ]);

  void addCategory(WishCategory category) {
    state = [...state, category];
  }
}

final wishCategoriesProvider = StateNotifierProvider<WishCategoriesNotifier, List<WishCategory>>((ref) {
  return WishCategoriesNotifier();
});
