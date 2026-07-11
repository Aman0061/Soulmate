class AchievementDefinition {
  final String key;
  final String title;
  final String description;
  final String emoji;
  final String category; // first_steps, moments, streaks, geography, time, romantic, legendary
  final int? targetCount; // для прогресс-баров (null если без прогресса)

  const AchievementDefinition({
    required this.key,
    required this.title,
    required this.description,
    required this.emoji,
    required this.category,
    this.targetCount,
  });

  static const List<AchievementDefinition> allAchievements = [
    // --- ПЕРВЫЕ ШАГИ ---
    AchievementDefinition(
      key: 'first_match',
      title: 'Первый мэтч',
      description: 'Соединились с партнёром',
      emoji: '💑',
      category: 'first_steps',
    ),
    AchievementDefinition(
      key: 'first_moment',
      title: 'Первый момент',
      description: 'Добавлен первый момент с фото',
      emoji: '📸',
      category: 'first_steps',
    ),
    AchievementDefinition(
      key: 'first_wishlist',
      title: 'Первое желание',
      description: 'Добавили первое место в список желаний',
      emoji: '💌',
      category: 'first_steps',
    ),
    AchievementDefinition(
      key: 'first_capsule',
      title: 'Первая капсула',
      description: 'Создали первую капсулу времени',
      emoji: '⏰',
      category: 'first_steps',
    ),

    // --- МОМЕНТЫ ---
    AchievementDefinition(
      key: 'moments_10',
      title: '10 моментов',
      description: 'Сохранили 10 совместных моментов',
      emoji: '🔟',
      category: 'moments',
      targetCount: 10,
    ),
    AchievementDefinition(
      key: 'moments_50',
      title: '50 моментов',
      description: 'Сохранили 50 совместных моментов',
      emoji: '🏅',
      category: 'moments',
      targetCount: 50,
    ),
    AchievementDefinition(
      key: 'moments_100',
      title: '100 моментов',
      description: 'Сохранили 100 совместных моментов',
      emoji: '💯',
      category: 'moments',
      targetCount: 100,
    ),
    AchievementDefinition(
      key: 'moments_365',
      title: '365 моментов',
      description: 'Сохранили 365 совместных моментов',
      emoji: '🌟',
      category: 'moments',
      targetCount: 365,
    ),

    // --- СТРИКИ ---
    AchievementDefinition(
      key: 'streak_3',
      title: '3 дня подряд',
      description: 'Заходили и сохраняли моменты 3 дня подряд',
      emoji: '🔥',
      category: 'streaks',
      targetCount: 3,
    ),
    AchievementDefinition(
      key: 'streak_7',
      title: 'Неделя вместе',
      description: 'Заходили и сохраняли моменты 7 дней подряд',
      emoji: '🔥',
      category: 'streaks',
      targetCount: 7,
    ),
    AchievementDefinition(
      key: 'streak_30',
      title: 'Месяц активности',
      description: 'Заходили и сохраняли моменты 30 дней подряд',
      emoji: '🔥',
      category: 'streaks',
      targetCount: 30,
    ),
    AchievementDefinition(
      key: 'streak_100',
      title: '100 дней подряд',
      description: 'Заходили и сохраняли моменты 100 дней подряд',
      emoji: '🔥',
      category: 'streaks',
      targetCount: 100,
    ),

    // --- ГЕОГРАФИЯ ---
    AchievementDefinition(
      key: 'places_5',
      title: 'Исследователи',
      description: 'Посетили 5 разных мест',
      emoji: '🗺',
      category: 'geography',
      targetCount: 5,
    ),
    AchievementDefinition(
      key: 'cities_3',
      title: 'Городские',
      description: 'Побывали в 3 разных городах',
      emoji: '🏙',
      category: 'geography',
      targetCount: 3,
    ),
    AchievementDefinition(
      key: 'cities_5',
      title: 'Глобтроттеры',
      description: 'Побывали в 5 разных городах',
      emoji: '🌍',
      category: 'geography',
      targetCount: 5,
    ),

    // --- ВРЕМЯ ВМЕСТЕ ---
    AchievementDefinition(
      key: 'days_30',
      title: 'Месяц вместе',
      description: 'Провели 30 дней в приложении',
      emoji: '📅',
      category: 'time',
      targetCount: 30,
    ),
    AchievementDefinition(
      key: 'days_180',
      title: 'Полгода',
      description: 'Провели 180 дней вместе',
      emoji: '🎂',
      category: 'time',
      targetCount: 180,
    ),
    AchievementDefinition(
      key: 'days_365',
      title: 'Год вместе',
      description: 'Провели целый год вместе',
      emoji: '🎉',
      category: 'time',
      targetCount: 365,
    ),
    AchievementDefinition(
      key: 'days_730',
      title: 'Два года',
      description: 'Провели два года вместе',
      emoji: '💍',
      category: 'time',
      targetCount: 730,
    ),

    // --- РОМАНТИЧЕСКИЕ ---
    AchievementDefinition(
      key: 'valentines_day',
      title: 'День влюблённых',
      description: 'Добавили совместный момент 14 февраля',
      emoji: '💝',
      category: 'romantic',
    ),
    AchievementDefinition(
      key: 'new_year',
      title: 'Новый год вместе',
      description: 'Добавили совместный момент 31 декабря',
      emoji: '🎄',
      category: 'romantic',
    ),
    AchievementDefinition(
      key: 'early_bird',
      title: 'Ранние пташки',
      description: 'Добавили момент раньше 8:00 утра',
      emoji: '🌅',
      category: 'romantic',
    ),
    AchievementDefinition(
      key: 'night_owl',
      title: 'Полуночники',
      description: 'Добавили момент после полуночи',
      emoji: '🌙',
      category: 'romantic',
    ),
    AchievementDefinition(
      key: 'anniversary_moment',
      title: 'Годовщина',
      description: 'Добавили момент в день годовщины ваших отношений',
      emoji: '🗓',
      category: 'romantic',
    ),

    // --- ЛЕГЕНДАРНЫЕ ---
    AchievementDefinition(
      key: 'all_basics',
      title: 'Идеальная пара',
      description: 'Разблокировали все базовые достижения',
      emoji: '👑',
      category: 'legendary',
    ),
    AchievementDefinition(
      key: 'streak_365',
      title: 'Ультра стрик',
      description: 'Заходили и сохраняли моменты 365 дней подряд',
      emoji: '💫',
      category: 'legendary',
      targetCount: 365,
    ),
    AchievementDefinition(
      key: 'moments_with_description',
      title: 'Летописцы',
      description: 'Сохранили 50 моментов с описанием',
      emoji: '📖',
      category: 'legendary',
      targetCount: 50,
    ),
  ];
}
