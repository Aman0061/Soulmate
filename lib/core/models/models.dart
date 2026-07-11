class UserModel {
  final String id;
  final String email;
  final String name;
  final String avatarUrl;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.avatarUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      avatarUrl: json['avatar_url'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'avatar_url': avatarUrl,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? avatarUrl,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}

enum CoupleStatus { pending, active }

enum CoupleMilestone { dating, inRelationship, engaged, married }

class CoupleModel {
  final String id;
  final String user1Id;
  final String? user2Id;
  final String inviteCode;
  final CoupleStatus status;
  final DateTime startedAt;
  final CoupleMilestone milestone;
  final DateTime createdAt;

  CoupleModel({
    required this.id,
    required this.user1Id,
    this.user2Id,
    required this.inviteCode,
    required this.status,
    required this.startedAt,
    required this.milestone,
    required this.createdAt,
  });

  factory CoupleModel.fromJson(Map<String, dynamic> json) {
    return CoupleModel(
      id: json['id'] as String,
      user1Id: json['user1_id'] as String,
      user2Id: json['user2_id'] as String?,
      inviteCode: json['invite_code'] as String,
      status: CoupleStatus.values.firstWhere(
        (e) => e.name == (json['status'] as String? ?? 'pending'),
        orElse: () => CoupleStatus.pending,
      ),
      startedAt: json['started_at'] != null 
          ? DateTime.parse(json['started_at'] as String)
          : DateTime.now(),
      milestone: CoupleMilestone.values.firstWhere(
        (e) => e.name == (json['milestone'] as String? ?? 'dating'),
        orElse: () => CoupleMilestone.dating,
      ),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user1_id': user1Id,
      'user2_id': user2Id,
      'invite_code': inviteCode,
      'status': status.name,
      'started_at': startedAt.toIso8601String(),
      'milestone': milestone.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  CoupleModel copyWith({
    String? id,
    String? user1Id,
    String? user2Id,
    String? inviteCode,
    CoupleStatus? status,
    DateTime? startedAt,
    CoupleMilestone? milestone,
    DateTime? createdAt,
  }) {
    return CoupleModel(
      id: id ?? this.id,
      user1Id: user1Id ?? this.user1Id,
      user2Id: user2Id ?? this.user2Id,
      inviteCode: inviteCode ?? this.inviteCode,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      milestone: milestone ?? this.milestone,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// One photo belonging to a moment, with its real pixel dimensions when
/// known (recorded at upload time). Dimensions are null for photos
/// uploaded before this was tracked, or if decoding failed.
class MomentPhoto {
  final String url;
  final int? width;
  final int? height;

  const MomentPhoto({required this.url, this.width, this.height});

  /// width / height, or null if dimensions weren't recorded.
  double? get aspectRatio {
    if (width == null || height == null || height == 0) return null;
    return width! / height!;
  }

  factory MomentPhoto.fromJson(Map<String, dynamic> json) {
    return MomentPhoto(
      url: json['photo_url'] as String,
      width: json['width'] as int?,
      height: json['height'] as int?,
    );
  }
}

class MomentModel {
  final String id;
  final String coupleId;
  final String authorId;
  final String photoUrl; // cover photo (first photo) -- feed/dashboard/map thumbnails use this
  final List<MomentPhoto> photos; // every photo with its real dimensions, in order
  final String description;
  final double? lat;
  final double? lng;
  final String? locationName;
  final DateTime createdAt;

  MomentModel({
    required this.id,
    required this.coupleId,
    required this.authorId,
    required this.photoUrl,
    List<MomentPhoto>? photos,
    required this.description,
    this.lat,
    this.lng,
    this.locationName,
    required this.createdAt,
  }) : photos = photos ?? [MomentPhoto(url: photoUrl)];

  /// Every photo's URL, in order -- for callers that only need the URLs.
  List<String> get photoUrls => photos.map((p) => p.url).toList();

  /// Aspect ratio (width/height) of the cover photo, or null for legacy
  /// moments uploaded before dimensions were recorded.
  double? get coverAspectRatio => photos.isNotEmpty ? photos.first.aspectRatio : null;

  /// Expects `moment_photos` to be embedded via a Postgrest join
  /// (`.select('*, moment_photos(photo_url, position, width, height)')`);
  /// falls back to just [photoUrl] if it wasn't requested or the moment
  /// predates the moment_photos table.
  factory MomentModel.fromJson(Map<String, dynamic> json) {
    final photoUrl = json['photo_url'] as String;

    List<MomentPhoto> photos = [MomentPhoto(url: photoUrl)];
    final rawPhotos = json['moment_photos'];
    if (rawPhotos is List && rawPhotos.isNotEmpty) {
      final sorted = List<Map<String, dynamic>>.from(rawPhotos)
        ..sort((a, b) => (a['position'] as int).compareTo(b['position'] as int));
      photos = sorted.map((p) => MomentPhoto.fromJson(p)).toList();
    }

    return MomentModel(
      id: json['id'] as String,
      coupleId: json['couple_id'] as String,
      authorId: json['author_id'] as String,
      photoUrl: photoUrl,
      photos: photos,
      description: json['description'] as String? ?? '',
      lat: json['lat'] != null ? (json['lat'] as num).toDouble() : null,
      lng: json['lng'] != null ? (json['lng'] as num).toDouble() : null,
      locationName: json['location_name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'couple_id': coupleId,
      'author_id': authorId,
      'photo_url': photoUrl,
      'description': description,
      'lat': lat,
      'lng': lng,
      'location_name': locationName,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

enum UserLocationStatus { home, work, moving }

class LocationModel {
  final String userId;
  final double lat;
  final double lng;
  final UserLocationStatus status;
  final DateTime updatedAt;

  LocationModel({
    required this.userId,
    required this.lat,
    required this.lng,
    required this.status,
    required this.updatedAt,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      userId: json['user_id'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      status: UserLocationStatus.values.firstWhere(
        (e) => e.name == (json['status'] as String? ?? 'moving'),
        orElse: () => UserLocationStatus.moving,
      ),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'lat': lat,
      'lng': lng,
      'status': status.name,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class TimeCapsuleModel {
  final String id;
  final String coupleId;
  final String authorId;
  final String message;
  final DateTime sealedAt;
  final DateTime opensAt;
  final bool isSealed;

  TimeCapsuleModel({
    required this.id,
    required this.coupleId,
    required this.authorId,
    required this.message,
    required this.sealedAt,
    required this.opensAt,
    required this.isSealed,
  });

  factory TimeCapsuleModel.fromJson(Map<String, dynamic> json) {
    return TimeCapsuleModel(
      id: json['id'] as String,
      coupleId: json['couple_id'] as String,
      authorId: json['author_id'] as String,
      message: json['message'] as String? ?? '',
      sealedAt: json['sealed_at'] != null 
          ? DateTime.parse(json['sealed_at'] as String)
          : DateTime.now(),
      opensAt: json['opens_at'] != null 
          ? DateTime.parse(json['opens_at'] as String)
          : DateTime.now(),
      isSealed: json['is_sealed'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'couple_id': coupleId,
      'author_id': authorId,
      'message': message,
      'sealed_at': sealedAt.toIso8601String(),
      'opens_at': opensAt.toIso8601String(),
      'is_sealed': isSealed,
    };
  }
}

class AnniversaryModel {
  final String id;
  final String coupleId;
  final String title;
  final String emoji;
  final DateTime date;

  AnniversaryModel({
    required this.id,
    required this.coupleId,
    required this.title,
    required this.emoji,
    required this.date,
  });

  factory AnniversaryModel.fromJson(Map<String, dynamic> json) {
    return AnniversaryModel(
      id: json['id'] as String,
      coupleId: json['couple_id'] as String,
      title: json['title'] as String,
      emoji: json['emoji'] as String? ?? '🎉',
      date: DateTime.parse(json['date'] as String),
    );
  }
}

class CommentItemData {
  final String authorName;
  final String avatarUrl;
  final String text;
  final String timeAgo;

  CommentItemData({
    required this.authorName,
    required this.avatarUrl,
    required this.text,
    required this.timeAgo,
  });
}

