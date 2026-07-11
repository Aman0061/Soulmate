import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../models/models.dart';
import '../models/wish_item.dart';

class SupabaseService {
  final SupabaseClient client = Supabase.instance.client;

  // =========================================================================
  // AUTHENTICATION
  // =========================================================================

  /// Get currently authenticated user's ID
  String? get currentUserId => client.auth.currentUser?.id;

  /// Check if user is logged in
  bool get isLoggedIn => client.auth.currentUser != null;

  /// Sign Up with Email & Password, and create User Profile
  Future<UserModel> signUp(String email, String password, String name) async {
    final AuthResponse res = await client.auth.signUp(
      email: email,
      password: password,
    );

    if (res.user == null) {
      throw Exception('Ошибка при регистрации пользователя');
    }

    // Insert user profile into public.users table
    final newUser = UserModel(
      id: res.user!.id,
      email: email,
      name: name,
      avatarUrl: '',
    );

    await client.from('users').insert(newUser.toJson());
    return newUser;
  }

  /// Sign In with Email & Password
  Future<UserModel> login(String email, String password) async {
    final AuthResponse res = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (res.user == null) {
      throw Exception('Ошибка входа');
    }

    // Fetch user profile from public.users table
    return await fetchUserProfile(res.user!.id);
  }

  /// Sign Out
  Future<void> logout() async {
    await client.auth.signOut();
  }

  /// Fetch User Profile by ID
  Future<UserModel> fetchUserProfile(String id) async {
    final data = await client.from('users').select().eq('id', id).maybeSingle();
    if (data == null) {
      throw Exception('Профиль пользователя не найден');
    }
    return UserModel.fromJson(data);
  }

  /// Update User Profile name and avatar url
  Future<UserModel> updateProfile({required String name, required String avatarUrl}) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Не авторизован');

    final updatedData = await client.from('users').update({
      'name': name,
      'avatar_url': avatarUrl,
    }).eq('id', userId).select().single();

    return UserModel.fromJson(updatedData);
  }

  /// Upload profile avatar to storage and return its public URL
  Future<String> uploadAvatar(File file) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Не авторизован');

    final extension = file.path.split('.').last;
    final fileName = 'avatar_${userId}_${DateTime.now().millisecondsSinceEpoch}.$extension';

    await client.storage.from('avatars').upload(fileName, file);
    return client.storage.from('avatars').getPublicUrl(fileName);
  }

  // =========================================================================
  // COUPLE MANAGEMENT
  // =========================================================================

  /// Fetch active or pending couple of current user
  Future<CoupleModel?> fetchCurrentCouple() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final List<dynamic> rawData = await client
        .from('couples')
        .select()
        .or('user1_id.eq.$userId,user2_id.eq.$userId');

    if (rawData.isEmpty) return null;

    final couplesList = List<Map<String, dynamic>>.from(rawData);

    // Prioritize active couple if multiple exist
    final activeCouple = couplesList.firstWhere(
      (row) => row['status'] == 'active',
      orElse: () => couplesList.first,
    );

    return CoupleModel.fromJson(activeCouple);
  }

  /// Create a pending couple and generate invite code.
  /// Retries with a fresh code if a (rare) unique-constraint collision occurs.
  Future<CoupleModel> createCouple(DateTime startedAt) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Не авторизован');

    const maxAttempts = 5;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final data = await client.from('couples').insert({
          'user1_id': userId,
          'invite_code': _generateInviteCode(),
          'status': 'pending',
          'started_at': startedAt.toIso8601String(),
          'milestone': 'dating',
        }).select().single();

        return CoupleModel.fromJson(data);
      } on PostgrestException catch (e) {
        final isDuplicateCode = e.code == '23505';
        if (!isDuplicateCode || attempt == maxAttempts) rethrow;
      }
    }
    throw Exception('Не удалось создать пару, попробуйте ещё раз');
  }

  /// Random invite code, e.g. SOUL-7K3PXQ. Uses a 32-symbol alphabet
  /// (ambiguous chars like O/0, I/1 excluded) for ~1 billion combinations,
  /// to keep collisions negligible even as the couples table grows.
  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = math.Random.secure();
    final code = List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
    return 'SOUL-$code';
  }

  /// Match using code (accept invite)
  Future<CoupleModel> acceptInvite(String inviteCode) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Не авторизован');

    // Find the pending couple with invite_code
    final coupleData = await client
        .from('couples')
        .select()
        .eq('invite_code', inviteCode)
        .eq('status', 'pending')
        .maybeSingle();

    if (coupleData == null) {
      throw Exception('Неверный код или приглашение уже активировано');
    }

    final couple = CoupleModel.fromJson(coupleData);
    if (couple.user1Id == userId) {
      throw Exception('Вы не можете использовать собственный код приглашения');
    }

    // Connect to this couple
    final updatedData = await client
        .from('couples')
        .update({
          'user2_id': userId,
          'status': 'active',
        })
        .eq('id', couple.id)
        .select()
        .single();

    return CoupleModel.fromJson(updatedData);
  }

  /// Listen to couple updates (matching events).
  /// Uses two server-side filtered channels (user1_id / user2_id) instead of
  /// subscribing to every row in the table, since a single Realtime filter
  /// can't express an OR condition.
  Stream<CoupleModel?> coupleRealtimeStream() {
    final userId = currentUserId;
    if (userId == null) return const Stream.empty();

    final controller = StreamController<CoupleModel?>.broadcast();

    // Fetch initial state
    fetchCurrentCouple().then((couple) {
      if (!controller.isClosed) {
        controller.add(couple);
      }
    });

    void handleChange(PostgresChangePayload payload) {
      final newRecord = payload.newRecord;
      if (newRecord.isNotEmpty) {
        controller.add(CoupleModel.fromJson(newRecord));
      }
    }

    final suffix = DateTime.now().microsecondsSinceEpoch;
    final channelAsUser1 = client
        .channel('couples:user1:$userId:$suffix')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'couples',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user1_id',
            value: userId,
          ),
          callback: handleChange,
        )
        .subscribe();

    final channelAsUser2 = client
        .channel('couples:user2:$userId:$suffix')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'couples',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user2_id',
            value: userId,
          ),
          callback: handleChange,
        )
        .subscribe();

    controller.onCancel = () {
      channelAsUser1.unsubscribe();
      channelAsUser2.unsubscribe();
      controller.close();
    };

    return controller.stream;
  }

  /// Update milestone
  Future<CoupleModel> updateMilestone(String coupleId, CoupleMilestone milestone) async {
    final data = await client
        .from('couples')
        .update({'milestone': milestone.name})
        .eq('id', coupleId)
        .select()
        .single();

    return CoupleModel.fromJson(data);
  }

  /// Update startedAt date
  Future<CoupleModel> updateCoupleStartDate(String coupleId, DateTime startedAt) async {
    final data = await client
        .from('couples')
        .update({'started_at': startedAt.toIso8601String()})
        .eq('id', coupleId)
        .select()
        .single();

    return CoupleModel.fromJson(data);
  }

  // =========================================================================
  // MOMENTS
  // =========================================================================

  /// Default page size for [fetchMoments].
  static const int momentsPageSize = 30;

  /// Fetch a page of moments, most recent first. Embeds each moment's full
  /// photo set via a join so the detail carousel doesn't need N extra
  /// requests.
  Future<List<MomentModel>> fetchMoments(
    String coupleId, {
    int offset = 0,
    int limit = momentsPageSize,
  }) async {
    final data = await client
        .from('moments')
        .select('*, moment_photos(photo_url, position, width, height)')
        .eq('couple_id', coupleId)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (data as List).map((m) => MomentModel.fromJson(m)).toList();
  }

  /// Decodes an image's real pixel dimensions from its raw bytes. Used to
  /// size feed/detail layouts by each photo's true aspect ratio instead of
  /// forcing a fixed box (which crops/decapitates whatever doesn't match).
  Future<(int, int)?> _decodeImageDimensions(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final dimensions = (frame.image.width, frame.image.height);
      frame.image.dispose();
      return dimensions;
    } catch (_) {
      return null;
    }
  }

  /// Add a moment with one or more local photos (or already-uploaded URLs).
  /// The first photo becomes the moment's cover (`photo_url`, used by the
  /// feed/dashboard/map thumbnails); every photo is also stored in
  /// `moment_photos` (with its real dimensions) for the detail carousel.
  Future<MomentModel> addMoment({
    required String coupleId,
    required String authorId,
    required List<String> photoPathsOrUrls,
    required String description,
    double? lat,
    double? lng,
    String? locationName,
  }) async {
    if (photoPathsOrUrls.isEmpty) {
      throw Exception('Нужна хотя бы одна фотография');
    }

    final List<MomentPhoto> uploadedPhotos = [];
    for (var i = 0; i < photoPathsOrUrls.length; i++) {
      final pathOrUrl = photoPathsOrUrls[i];
      if (pathOrUrl.startsWith('http')) {
        uploadedPhotos.add(MomentPhoto(url: pathOrUrl));
        continue;
      }
      final file = File(pathOrUrl);
      if (!await file.exists()) continue;

      final bytes = await file.readAsBytes();
      final extension = pathOrUrl.split('.').last;
      final fileName =
          'moment_${DateTime.now().microsecondsSinceEpoch}_${i}_${coupleId.substring(0, 5)}.$extension';
      await client.storage.from('moments').upload(fileName, file);
      final publicUrl = client.storage.from('moments').getPublicUrl(fileName);

      final dimensions = await _decodeImageDimensions(bytes);
      uploadedPhotos.add(MomentPhoto(url: publicUrl, width: dimensions?.$1, height: dimensions?.$2));

      // We already have these exact bytes on-device (just uploaded them) --
      // seed CachedNetworkImage's cache so the moment we're about to show
      // doesn't immediately re-download the file we just sent.
      try {
        await DefaultCacheManager().putFile(publicUrl, bytes, fileExtension: extension);
      } catch (_) {
        // Pure optimization -- a failure here shouldn't block saving the moment.
      }
    }

    if (uploadedPhotos.isEmpty) {
      throw Exception('Не удалось загрузить фотографии');
    }

    final newMomentData = await client.from('moments').insert({
      'couple_id': coupleId,
      'author_id': authorId,
      'photo_url': uploadedPhotos.first.url,
      'description': description,
      'lat': lat,
      'lng': lng,
      'location_name': locationName,
    }).select().single();

    final momentId = newMomentData['id'] as String;

    await client.from('moment_photos').insert([
      for (var i = 0; i < uploadedPhotos.length; i++)
        {
          'moment_id': momentId,
          'photo_url': uploadedPhotos[i].url,
          'position': i,
          'width': uploadedPhotos[i].width,
          'height': uploadedPhotos[i].height,
        },
    ]);

    return MomentModel(
      id: momentId,
      coupleId: coupleId,
      authorId: authorId,
      photoUrl: uploadedPhotos.first.url,
      photos: uploadedPhotos,
      description: description,
      lat: lat,
      lng: lng,
      locationName: locationName,
      createdAt: DateTime.parse(newMomentData['created_at'] as String),
    );
  }

  /// Update moment description and location
  Future<MomentModel> updateMoment({
    required String momentId,
    required String description,
    String? locationName,
  }) async {
    final data = await client
        .from('moments')
        .update({
          'description': description,
          'location_name': locationName,
        })
        .eq('id', momentId)
        .select()
        .single();

    return MomentModel.fromJson(data);
  }

  /// Delete a moment (author only, enforced by RLS)
  Future<void> deleteMoment(String momentId) async {
    await client.from('moments').delete().eq('id', momentId);
  }

  // =========================================================================
  // GPS GEOLOCATION
  // =========================================================================

  /// Fetch user location
  Future<LocationModel?> fetchLocation(String userId) async {
    final data = await client.from('locations').select().eq('user_id', userId).maybeSingle();
    if (data == null) return null;
    return LocationModel.fromJson(data);
  }

  /// Update current user's GPS coords
  Future<LocationModel> updateMyLocation(double lat, double lng, UserLocationStatus status) async {
    final userId = currentUserId;
    if (userId == null) throw Exception('Не авторизован');

    final data = await client.from('locations').upsert({
      'user_id': userId,
      'lat': lat,
      'lng': lng,
      'status': status.name,
      'updated_at': DateTime.now().toIso8601String(),
    }).select().single();

    return LocationModel.fromJson(data);
  }

  /// Partner location stream (Realtime), filtered server-side so we only
  /// receive changes for this specific partner rather than every user's
  /// location update.
  Stream<LocationModel> partnerLocationStream(String partnerId) {
    final controller = StreamController<LocationModel>.broadcast();

    // Fetch initial location
    fetchLocation(partnerId).then((loc) {
      if (loc != null && !controller.isClosed) {
        controller.add(loc);
      }
    });

    final channel = client
        .channel('locations:$partnerId:${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'locations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: partnerId,
          ),
          callback: (payload) {
            final newRecord = payload.newRecord;
            if (newRecord.isNotEmpty) {
              controller.add(LocationModel.fromJson(newRecord));
            }
          },
        )
        .subscribe();

    controller.onCancel = () {
      channel.unsubscribe();
      controller.close();
    };

    return controller.stream;
  }

  // =========================================================================
  // TIME CAPSULES
  // =========================================================================

  /// Fetch time capsules (capped -- couples curate these manually, so a
  /// generous cap is just a safety net against unbounded growth, not a UX
  /// pagination flow like moments).
  Future<List<TimeCapsuleModel>> fetchTimeCapsules(String coupleId) async {
    final data = await client
        .from('time_capsules')
        .select()
        .eq('couple_id', coupleId)
        .order('sealed_at', ascending: false)
        .limit(300);

    return (data as List).map((tc) => TimeCapsuleModel.fromJson(tc)).toList();
  }

  /// Create time capsule
  Future<TimeCapsuleModel> createTimeCapsule({
    required String coupleId,
    required String authorId,
    required String message,
    required DateTime opensAt,
  }) async {
    final data = await client.from('time_capsules').insert({
      'couple_id': coupleId,
      'author_id': authorId,
      'message': message,
      'opens_at': opensAt.toIso8601String(),
      'sealed_at': DateTime.now().toIso8601String(),
      'is_sealed': true,
    }).select().single();

    return TimeCapsuleModel.fromJson(data);
  }

  // =========================================================================
  // WISHLIST
  // =========================================================================

  /// Fetch wishlist items (capped -- see [fetchTimeCapsules] for rationale)
  Future<List<WishItem>> fetchWishlist(String coupleId, String currentUserId, String? partnerAvatarUrl) async {
    final data = await client
        .from('wishlist')
        .select()
        .eq('couple_id', coupleId)
        .order('created_at', ascending: true)
        .limit(300);

    return (data as List).map((row) {
      final addedBy = row['added_by'] as String?;
      final String? itemAvatarUrl = (addedBy == currentUserId) ? null : partnerAvatarUrl;

      return WishItem(
        id: row['id'].toString(),
        title: row['title'] as String,
        location: row['location'] as String? ?? '',
        category: WishCategory.values.firstWhere(
          (c) => c.id == (row['category'] as String),
          orElse: () => WishCategory.other,
        ),
        isLiked: row['is_liked'] as bool? ?? true,
        isCompleted: row['is_completed'] as bool? ?? false,
        avatarUrl: itemAvatarUrl,
      );
    }).toList();
  }

  /// Add wishlist item
  Future<WishItem> addWishItem({
    required String coupleId,
    required String title,
    required String location,
    required WishCategory category,
  }) async {
    final userId = currentUserId;
    final row = await client.from('wishlist').insert({
      'couple_id': coupleId,
      'added_by': userId,
      'title': title,
      'location': location,
      'category': category.id,
      'is_liked': true,
      'is_completed': false,
    }).select().single();

    return WishItem(
      id: row['id'].toString(),
      title: row['title'] as String,
      location: row['location'] as String? ?? '',
      category: WishCategory.values.firstWhere(
        (c) => c.id == (row['category'] as String),
        orElse: () => WishCategory.other,
      ),
      isLiked: row['is_liked'] as bool? ?? true,
      isCompleted: row['is_completed'] as bool? ?? false,
      avatarUrl: null, // Just added by me
    );
  }

  /// Update wishlist item (toggle like, toggle complete, edit)
  Future<void> updateWishItem({
    required String id,
    String? title,
    String? location,
    WishCategory? category,
    bool? isLiked,
    bool? isCompleted,
  }) async {
    final Map<String, dynamic> updates = {};
    if (title != null) updates['title'] = title;
    if (location != null) updates['location'] = location;
    if (category != null) updates['category'] = category.id;
    if (isLiked != null) updates['is_liked'] = isLiked;
    if (isCompleted != null) updates['is_completed'] = isCompleted;

    if (updates.isEmpty) return;

    await client.from('wishlist').update(updates).eq('id', id);
  }

  /// Delete wishlist item
  Future<void> deleteWishItem(String id) async {
    await client.from('wishlist').delete().eq('id', id);
  }

  // =========================================================================
  // MOMENTS COMMENTS
  // =========================================================================

  /// Fetch comments for a moment
  Future<List<CommentItemData>> fetchComments(String momentId) async {
    final data = await client
        .from('moment_comments')
        .select('*, users!inner(name, avatar_url)')
        .eq('moment_id', momentId)
        .order('created_at', ascending: true);

    return (data as List).map((row) {
      final user = row['users'] as Map<String, dynamic>;
      final createdAt = DateTime.parse(row['created_at'] as String);
      
      // Calculate time ago
      final diff = DateTime.now().difference(createdAt);
      String timeAgo = 'Только что';
      if (diff.inDays > 0) {
        timeAgo = '${diff.inDays} д. назад';
      } else if (diff.inHours > 0) {
        timeAgo = '${diff.inHours} ч. назад';
      } else if (diff.inMinutes > 0) {
        timeAgo = '${diff.inMinutes} мин. назад';
      }

      return CommentItemData(
        authorName: user['name'] as String? ?? 'Аноним',
        avatarUrl: user['avatar_url'] as String? ?? '',
        text: row['text'] as String,
        timeAgo: timeAgo,
      );
    }).toList();
  }

  /// Add comment to a moment
  Future<CommentItemData> addComment({
    required String momentId,
    required String authorId,
    required String text,
  }) async {
    final row = await client.from('moment_comments').insert({
      'moment_id': momentId,
      'author_id': authorId,
      'text': text,
    }).select('*, users!inner(name, avatar_url)').single();

    final user = row['users'] as Map<String, dynamic>;

    return CommentItemData(
      authorName: user['name'] as String? ?? 'Аноним',
      avatarUrl: user['avatar_url'] as String? ?? '',
      text: row['text'] as String,
      timeAgo: 'Только что',
    );
  }

  // =========================================================================
  // ANNIVERSARIES
  // =========================================================================

  /// Fetch custom anniversaries for a couple. Does not include the
  /// synthetic "started dating" entry, which is derived client-side from
  /// couples.started_at.
  Future<List<AnniversaryModel>> fetchAnniversaries(String coupleId) async {
    final data = await client
        .from('anniversaries')
        .select()
        .eq('couple_id', coupleId)
        .order('date', ascending: true);

    return (data as List).map((a) => AnniversaryModel.fromJson(a)).toList();
  }

  /// Add a custom anniversary
  Future<AnniversaryModel> addAnniversary({
    required String coupleId,
    required String title,
    required String emoji,
    required DateTime date,
  }) async {
    final data = await client.from('anniversaries').insert({
      'couple_id': coupleId,
      'title': title,
      'emoji': emoji,
      'date': DateTime(date.year, date.month, date.day).toIso8601String(),
    }).select().single();

    return AnniversaryModel.fromJson(data);
  }

  /// Delete a custom anniversary
  Future<void> deleteAnniversary(String id) async {
    await client.from('anniversaries').delete().eq('id', id);
  }
}

// Supabase Service Provider
final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});
