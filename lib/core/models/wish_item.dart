import 'package:flutter/material.dart';

// ─── Wish Category ────────────────────────────────────────────────────────────

class WishCategory {
  final String id;
  final String label;
  final IconData icon;

  const WishCategory({
    required this.id,
    required this.label,
    required this.icon,
  });

  static const WishCategory restaurants = WishCategory(
    id: 'restaurants',
    label: 'Рестораны',
    icon: Icons.restaurant_rounded,
  );
  static const WishCategory travel = WishCategory(
    id: 'travel',
    label: 'Путешествия',
    icon: Icons.landscape_rounded,
  );
  static const WishCategory activities = WishCategory(
    id: 'activities',
    label: 'Развлечения',
    icon: Icons.theater_comedy_rounded,
  );
  static const WishCategory other = WishCategory(
    id: 'other',
    label: 'Другое',
    icon: Icons.star_rounded,
  );

  static const List<WishCategory> values = [
    restaurants,
    travel,
    activities,
    other,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WishCategory && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ─── Wish Item ────────────────────────────────────────────────────────────────

class WishItem {
  final String id;
  final String title;
  final String location;
  final WishCategory category;
  final bool isLiked;
  final bool isCompleted;

  /// null означает «Я», иначе — URL аватара
  final String? avatarUrl;

  const WishItem({
    required this.id,
    required this.title,
    this.location = '',
    required this.category,
    this.isLiked = true,
    this.isCompleted = false,
    this.avatarUrl,
  });

  WishItem copyWith({
    bool? isLiked,
    bool? isCompleted,
    String? title,
    String? location,
    WishCategory? category,
  }) {
    return WishItem(
      id: id,
      title: title ?? this.title,
      location: location ?? this.location,
      category: category ?? this.category,
      isLiked: isLiked ?? this.isLiked,
      isCompleted: isCompleted ?? this.isCompleted,
      avatarUrl: avatarUrl,
    );
  }
}
