# Home Dashboard "Тёплый минимал" Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reskin the Soulmate app's home dashboard screen and shared bottom navigation to match the "1a — Тёплый минимал" (Manrope, cream + coral) design exported from Claude Design, without touching any other screen, provider, or business logic.

**Architecture:** In-place restyle. All existing widget classes in `home_dashboard.dart` (`_CounterCard`, `_PartnerCard`, `_MomentCard`, `_EmptyMomentsCard`, `_WaitingForPartnerCard`, heart-particle animation, quick-view overlay) and in `app_shell.dart` (`_StitchBottomNav`, `_NavItem`, `_CenterFab`) keep their current structure, providers, and state handling. Only their visual properties (colors, radii, spacing, fonts) change, driven by new tokens added to `AppColors`. One new small feature is added (dot-pagination under the moments row) because the design explicitly calls for it and it doesn't exist in the current code.

**Tech Stack:** Flutter, Riverpod, `google_fonts` package (already a dependency — used for the new Manrope font, no pubspec change needed).

## Global Constraints

- Source of truth for every visual value in this plan is the `id="1a"` block in `assets/Soulmate Redesign (standalone).html` and the approved spec at `docs/superpowers/specs/2026-07-09-home-dashboard-warm-redesign-design.md`. Follow those values exactly; do not improvise different colors/sizes.
- **Never modify or rename an existing token in `lib/core/theme/design_system.dart`.** Only add new ones (prefixed `warm*`). Every other screen in the app depends on the current values.
- **Never introduce `isDark`/dark-mode branching in the touched widgets going forward.** The new design is light-only by explicit user decision (spec §"Тёмная тема") — remove existing `isDark` ternaries in touched code and hardcode the light/new values.
- Do not touch: `app_drawer.dart`, any screen other than `home_dashboard.dart`, and any provider/service file. If a step in this plan seems to require touching one of those, stop and flag it instead of proceeding.
- **This project has no git repository initialized** (`git status` fails — there is no `.git` directory). Every task below ends with a "Commit" step per the standard template; in this repo, treat that step as **verify the file compiles and visually looks right, then move on** — do not run `git` commands.
- No automated UI tests exist in this project (`test/widget_test.dart` is a single unauthenticated smoke test, unrelated to styling). Verification for every task is `flutter analyze <file>` (must report "No issues found!") plus, for the final task, a manual visual pass in Chrome. This is a deliberate deviation from TDD, matching what the approved spec states under "Тестирование" — do not attempt to add a widget-test harness as part of this plan, that's out of scope.

---

## Task 1: Add "warm" design tokens

**Files:**
- Modify: `lib/core/theme/design_system.dart:109` (end of `AppColors` class)

**Interfaces:**
- Produces: `AppColors.warmCream`, `AppColors.warmTextPrimary`, `AppColors.warmTextSecondary`, `AppColors.warmTextTertiary`, `AppColors.warmCoral`, `AppColors.warmCoralLight`, `AppColors.warmOnline`, `AppColors.warmDotInactive`, `AppColors.warmNavBorder` — all `Color` constants, consumed by every later task in this plan.

- [ ] **Step 1: Add the new tokens**

Find this exact block near the end of the `AppColors` class:

```dart
  static const Color darkTextMuted = Color(0xFF55556A);
}
```

Replace it with:

```dart
  static const Color darkTextMuted = Color(0xFF55556A);

  // ─── "Тёплый минимал" home dashboard redesign (variant 1a) ───
  // Additive only. Consumed exclusively by home_dashboard.dart and the
  // shared bottom nav in app_shell.dart — every other screen keeps using
  // the tokens above unchanged.
  static const Color warmCream = Color(0xFFFBF6F1);
  static const Color warmTextPrimary = Color(0xFF2B2320);
  static const Color warmTextSecondary = Color(0xFF8A8078);
  static const Color warmTextTertiary = Color(0xFFB8ADA3);
  static const Color warmCoral = Color(0xFFF6432E);
  static const Color warmCoralLight = Color(0xFFFF8A5B);
  static const Color warmOnline = Color(0xFF2BB673);
  static const Color warmDotInactive = Color(0xFFE5D8CE);
  static const Color warmNavBorder = Color(0x0F000000); // black @ 6% alpha
}
```

- [ ] **Step 2: Verify**

Run: `flutter analyze lib/core/theme/design_system.dart`
Expected: `No issues found!`

- [ ] **Step 3: Commit**

No git repo in this project — just confirm Step 2 passed and move to Task 2.

---

## Task 2: Restyle `build()` — scaffold, header, section title, heart button, quick-view overlay

This is one task because all these pieces share the same local color variables declared at the top of `build()`; removing those variables only compiles once every usage site in the method is updated together.

**Files:**
- Modify: `lib/features/home/screens/home_dashboard.dart` (top-level helper + `_HomeDashboardState.build()`, lines ~1-503)

**Interfaces:**
- Consumes: `AppColors.warm*` from Task 1
- Produces: top-level `TextStyle _manrope(double fontSize, FontWeight weight, Color color, {double? letterSpacing, double? height})` helper — consumed by Tasks 3, 4, 5, 6 in this same file.

- [ ] **Step 1: Add the `_manrope` text-style helper**

Find the top of the file (right after the imports, before `class _DashboardMomentData`). Add this new top-level function there:

```dart
/// Shared Manrope text style for the "Тёплый минимал" home dashboard
/// redesign. Local to this file on purpose — the rest of the app still
/// uses AppTypography (DM Sans / Playfair Display) via design_system.dart.
TextStyle _manrope(
  double fontSize,
  FontWeight weight,
  Color color, {
  double? letterSpacing,
  double? height,
}) {
  return GoogleFonts.manrope(
    fontSize: fontSize,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}
```

- [ ] **Step 2: Remove the isDark-derived local variables and set the scaffold background**

Find this exact block:

```dart
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final momentsState = ref.watch(momentsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final days =
        authState.couple != null ? _daysTogether(authState.couple!.startedAt) : 0;
    final dateStr = authState.couple != null
        ? DateFormat('d MMMM yyyy', 'ru').format(authState.couple!.startedAt)
        : '—';

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderInput = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final scaffoldBg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final heartBg = isDark ? AppColors.darkSurfaceElevated : AppColors.momentCardTint;
    final heartBorder = isDark ? AppColors.darkBorder : AppColors.primaryFixed.withValues(alpha: 0.4);

    return Scaffold(
      backgroundColor: scaffoldBg,
```

Replace it with:

```dart
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final momentsState = ref.watch(momentsProvider);

    final days =
        authState.couple != null ? _daysTogether(authState.couple!.startedAt) : 0;
    final dateStr = authState.couple != null
        ? DateFormat('d MMMM yyyy', 'ru').format(authState.couple!.startedAt)
        : '—';

    return Scaffold(
      backgroundColor: AppColors.warmCream,
```

- [ ] **Step 3: Restyle the header row**

Find this exact block:

```dart
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.menu_rounded,
                              color: theme.primaryColor, size: 26),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const Spacer(),
                        Text('Soulmate',
                            style: AppTypography.displayTitle(theme.primaryColor)),
                        const Spacer(),
                        // Current User avatar (tappable to go to Profile)
                        GestureDetector(
                          onTap: () {
                            ref.read(homeTabIndexProvider.notifier).state = 4; // profile tab
                          },
                          child: _AvatarWithBorder(
                            url: authState.user?.avatarUrl ?? '',
                            radius: 16,
                          ),
                        ),
                      ],
                    ),
```

Replace it with:

```dart
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.menu_rounded,
                              color: AppColors.warmTextPrimary, size: 26),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const Spacer(),
                        Text('Soulmate',
                            style: _manrope(20, FontWeight.w800, AppColors.warmTextPrimary,
                                letterSpacing: -0.3)),
                        const Spacer(),
                        // Current User avatar (tappable to go to Profile)
                        GestureDetector(
                          onTap: () {
                            ref.read(homeTabIndexProvider.notifier).state = 4; // profile tab
                          },
                          child: _AvatarWithBorder(
                            url: authState.user?.avatarUrl ?? '',
                            radius: 16,
                          ),
                        ),
                      ],
                    ),
```

- [ ] **Step 4: Restyle the "Недавние моменты" section title and the "See all" link**

Find this exact block:

```dart
                      // ── Recent Moments section header ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              'Недавние моменты',
                              style: AppTypography.sectionTitle(textPrimary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          TextButton(
                            onPressed: () {
                              ref.read(homeTabIndexProvider.notifier).state = 3; // memories tab
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'СМОТРЕТЬ ВСЕ',
                              style: AppTypography.labelCaps(theme.primaryColor),
                            ),
                          ),
                        ],
                      ),
```

Replace it with:

```dart
                      // ── Recent Moments section header ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              'Недавние моменты',
                              style: _manrope(19, FontWeight.w800, AppColors.warmTextPrimary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          TextButton(
                            onPressed: () {
                              ref.read(homeTabIndexProvider.notifier).state = 3; // memories tab
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Все →',
                              style: _manrope(12, FontWeight.w700, AppColors.warmCoral),
                            ),
                          ),
                        ],
                      ),
```

- [ ] **Step 5: Restyle the heart button**

Find this exact block:

```dart
                      // ── Heart Button ──
                      Center(
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: _sendLove,
                              child: ScaleTransition(
                                scale: _heartScale,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: heartBg,
                                    border: Border.all(
                                        color: heartBorder,
                                        width: 2),
                                    boxShadow: [AppShadows.heart],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text('❤️',
                                      style: TextStyle(fontSize: 30)),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Нажми, чтобы напомнить о себе',
                              style: AppTypography.bodySm(textSecondary),
                            ),
                          ],
                        ),
                      ),
```

Replace it with:

```dart
                      // ── Heart Button ──
                      Center(
                        child: Column(
                          children: [
                            GestureDetector(
                              onTap: _sendLove,
                              child: ScaleTransition(
                                scale: _heartScale,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.warmCream,
                                    border: Border.all(
                                        color: AppColors.warmCoral.withValues(alpha: 0.4),
                                        width: 2),
                                    boxShadow: [AppShadows.heart],
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text('❤️',
                                      style: TextStyle(fontSize: 30)),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Нажми, чтобы напомнить о себе',
                              style: _manrope(13, FontWeight.w500, AppColors.warmTextSecondary),
                            ),
                          ],
                        ),
                      ),
```

- [ ] **Step 6: Restyle the quick-view overlay**

Find this exact block:

```dart
                    width: MediaQuery.of(context).size.width * 0.84,
                    height: MediaQuery.of(context).size.height * 0.52,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                      borderRadius: AppBorderRadius.xxl,
                      boxShadow: [AppShadows.xl],
                      border: Border.all(
                        color: borderInput,
                        width: 1.5,
                      ),
                    ),
```

Replace it with:

```dart
                    width: MediaQuery.of(context).size.width * 0.84,
                    height: MediaQuery.of(context).size.height * 0.52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppBorderRadius.xxl,
                      boxShadow: [AppShadows.xl],
                      border: Border.all(
                        color: AppColors.warmDotInactive,
                        width: 1.5,
                      ),
                    ),
```

Then find this exact block (the title/location/divider/close-hint inside the same overlay):

```dart
                                Text(
                                  _quickViewMoment!.title,
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_rounded,
                                      size: 16,
                                      color: theme.primaryColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        _quickViewMoment!.location,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 14,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Divider(color: borderInput, height: 1),
                                const SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'Кликните, чтобы закрыть',
                                    style: GoogleFonts.dmSans(
                                      fontSize: 11,
                                      color: textSecondary.withValues(alpha: 0.7),
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
```

Replace it with:

```dart
                                Text(
                                  _quickViewMoment!.title,
                                  style: _manrope(22, FontWeight.w700, AppColors.warmTextPrimary),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 16,
                                      color: AppColors.warmCoral,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        _quickViewMoment!.location,
                                        style: _manrope(14, FontWeight.w500, AppColors.warmTextSecondary),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                const Divider(color: AppColors.warmDotInactive, height: 1),
                                const SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'Кликните, чтобы закрыть',
                                    style: _manrope(11, FontWeight.w500,
                                        AppColors.warmTextSecondary.withValues(alpha: 0.7)),
                                  ),
                                ),
```

- [ ] **Step 7: Verify**

Run: `flutter analyze lib/features/home/screens/home_dashboard.dart`
Expected: `No issues found!` (there will still be errors at this point if Tasks 3-6 haven't run yet, because `_CounterCard`/`_PartnerCard`/etc. are separate classes not yet touched — that's fine, those classes don't reference the variables removed in this task. If `flutter analyze` reports anything about `_CounterCard`, `_PartnerCard`, `_MomentCard`, `_WaitingForPartnerCard`, or `_EmptyMomentsCard`, ignore it for this task — those are Tasks 3-6.)

- [ ] **Step 8: Commit**

No git repo — confirm Step 7 passed and move to Task 3.

---

## Task 3: Restyle `_CounterCard`

**Files:**
- Modify: `lib/features/home/screens/home_dashboard.dart:515-629` (class `_CounterCard`)

**Interfaces:**
- Consumes: `_manrope` helper and `AppColors.warm*` from Tasks 1-2

- [ ] **Step 1: Replace the whole `_CounterCard.build()` method**

Find this exact block:

```dart
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardCounter),
      decoration: BoxDecoration(
        color: AppColors.inverseSurface,
        borderRadius: AppBorderRadius.xxl,
        boxShadow: [AppShadows.md],
      ),
      child: Stack(
        children: [
          // Decorative gradient blobs
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryContainer.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceTint.withValues(alpha: 0.10),
              ),
            ),
          ),

          // Lock icon if not linked
          if (!isLinked)
            const Positioned(
              top: 4,
              right: 4,
              child: Icon(
                Icons.lock_outline_rounded,
                color: Colors.white38,
                size: 24,
              ),
            ),

          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'НАШ ПУТЬ',
                style: AppTypography.labelCaps(AppColors.secondaryFixedDim),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    isLinked ? '$days' : '0',
                    style: AppTypography.counterDisplay(
                        AppColors.surfaceContainerLowest),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    _getDayEnding(isLinked ? days : 0),
                    style: AppTypography.bodyLg(AppColors.tertiaryFixedDim),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  if (isLinked) ...[
                    const Icon(Icons.favorite_rounded,
                        color: AppColors.primaryFixed, size: 16),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Начало: $dateStr',
                      style:
                          AppTypography.bodyMd(AppColors.surfaceContainerLowest),
                    ),
                  ] else ...[
                    Text(
                      'Твоя история начинается сегодня ❤️',
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

Replace it with:

```dart
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.warmCoral, AppColors.warmCoralLight],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          // Lock icon if not linked
          if (!isLinked)
            const Positioned(
              top: 4,
              right: 4,
              child: Icon(
                Icons.lock_outline_rounded,
                color: Colors.white38,
                size: 24,
              ),
            ),

          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'НАШ ПУТЬ',
                style: _manrope(11, FontWeight.w700, Colors.white.withValues(alpha: 0.85),
                    letterSpacing: 1.2),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    isLinked ? '$days' : '0',
                    style: _manrope(52, FontWeight.w800, Colors.white, height: 1),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    _getDayEnding(isLinked ? days : 0),
                    style: _manrope(15, FontWeight.w600, Colors.white.withValues(alpha: 0.9)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  if (isLinked) ...[
                    const Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Начало: $dateStr',
                      style: _manrope(13, FontWeight.w600, Colors.white.withValues(alpha: 0.9)),
                    ),
                  ] else ...[
                    Text(
                      'Твоя история начинается сегодня ❤️',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

Note: the two decorative background circles ("blobs") are removed — they were tuned for the old solid dark card and don't appear in the mockup's flat gradient card.

- [ ] **Step 2: Verify**

Run: `flutter analyze lib/features/home/screens/home_dashboard.dart`
Expected: no errors mentioning `_CounterCard`. (Errors about `_PartnerCard`/`_MomentCard`/etc. are still expected until their tasks run.)

- [ ] **Step 3: Commit**

No git repo — confirm Step 2 passed and move to Task 4.

---

## Task 4: Restyle `_PartnerCard`

**Files:**
- Modify: `lib/features/home/screens/home_dashboard.dart:632-837` (class `_PartnerCard`)

**Interfaces:**
- Consumes: `_manrope` helper and `AppColors.warm*` from Tasks 1-2

- [ ] **Step 1: Replace the local color variables and status logic at the top of `build()`**

Find this exact block:

```dart
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBgStart = isDark ? const Color(0xFF2C1B20) : AppColors.momentCardTint;
    final cardBgEnd = isDark ? AppColors.darkSurfaceElevated : AppColors.surface;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.borderLight.withValues(alpha: 0.5);
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.onSurface;
    final statusBg = isDark ? AppColors.darkSurface : AppColors.surfaceContainerLowest;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.onSurfaceVariant;

    final locationState = ref.watch(locationProvider);
    final partnerLoc = locationState.partnerLocation;
    final myLoc = locationState.myLocation;
    final isOnline = _checkIsOnline(partnerLoc?.updatedAt);

    IconData statusIcon = Icons.location_on_rounded;
    String statusText = 'Местоположение неизвестно';
    Color statusColor = AppColors.tertiary;

    if (partnerLoc != null) {
      if (partnerLoc.status == UserLocationStatus.home) {
        statusIcon = Icons.home_rounded;
        statusText = 'Дома';
        statusColor = AppColors.primary;
      } else if (partnerLoc.status == UserLocationStatus.work) {
        statusIcon = Icons.work_rounded;
        statusText = 'На работе';
        statusColor = AppColors.primary;
      } else {
        statusIcon = Icons.directions_run_rounded;
        statusText = 'В пути';
        statusColor = AppColors.primary;
      }
    }
```

Replace it with:

```dart
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationState = ref.watch(locationProvider);
    final partnerLoc = locationState.partnerLocation;
    final myLoc = locationState.myLocation;
    final isOnline = _checkIsOnline(partnerLoc?.updatedAt);

    IconData statusIcon = Icons.location_on_rounded;
    String statusText = 'Местоположение неизвестно';
    Color statusColor = AppColors.warmTextTertiary;

    if (partnerLoc != null) {
      if (partnerLoc.status == UserLocationStatus.home) {
        statusIcon = Icons.home_rounded;
        statusText = 'Дома';
        statusColor = AppColors.warmCoral;
      } else if (partnerLoc.status == UserLocationStatus.work) {
        statusIcon = Icons.work_rounded;
        statusText = 'На работе';
        statusColor = AppColors.warmCoral;
      } else {
        statusIcon = Icons.directions_run_rounded;
        statusText = 'В пути';
        statusColor = AppColors.warmCoral;
      }
    }
```

- [ ] **Step 2: Replace the card container decoration**

Find this exact block:

```dart
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.cardPartner),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cardBgStart, cardBgEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppBorderRadius.xxl,
          border: Border.all(color: borderCol),
          boxShadow: [AppShadows.md],
        ),
```

Replace it with:

```dart
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              offset: const Offset(0, 1),
              blurRadius: 3,
            ),
          ],
        ),
```

- [ ] **Step 3: Restyle the avatar, online dot, name, status chips, and chevron**

Find this exact block:

```dart
            // Avatar
            Stack(
              children: [
                _AvatarWithBorder(
                  url: authState.partner?.avatarUrl ?? '',
                  radius: 28,
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOnline ? AppColors.successOnline : Colors.grey.shade400,
                      border: Border.all(
                          color: isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceContainerLowest,
                          width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),

            // Name + Status
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    authState.partner?.name ?? 'Партнёр',
                    style: AppTypography.cardTitle(textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: AppBorderRadius.full,
                          border: Border.all(color: borderCol),
                          boxShadow: [AppShadows.sm],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon,
                                size: 13, color: statusColor),
                            const SizedBox(width: 4),
                            Text(statusText,
                                style: AppTypography.bodySm(textSecondary)),
                          ],
                        ),
                      ),
                      if (distanceStr.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: AppBorderRadius.full,
                            border: Border.all(color: borderCol),
                            boxShadow: [AppShadows.sm],
                          ),
                          child: Text(
                            distanceStr,
                            style: AppTypography.bodySm(textSecondary),
                          ),
                        ),
                      if (partnerLoc != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: AppBorderRadius.full,
                            border: Border.all(color: borderCol),
                            boxShadow: [AppShadows.sm],
                          ),
                          child: Text(
                            isOnline ? 'В сети' : 'Был(а) $timeAgoStr',
                            style: AppTypography.bodySm(
                              isOnline ? AppColors.successOnline : textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Icon(Icons.chevron_right_rounded, color: textSecondary),
```

Replace it with:

```dart
            // Avatar
            Stack(
              children: [
                _AvatarWithBorder(
                  url: authState.partner?.avatarUrl ?? '',
                  radius: 24,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOnline ? AppColors.warmOnline : Colors.grey.shade400,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),

            // Name + Status
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    authState.partner?.name ?? 'Партнёр',
                    style: _manrope(15, FontWeight.w700, AppColors.warmTextPrimary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppBorderRadius.full,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon,
                                size: 13, color: statusColor),
                            const SizedBox(width: 4),
                            Text(statusText,
                                style: _manrope(12.5, FontWeight.w500, AppColors.warmTextSecondary)),
                          ],
                        ),
                      ),
                      if (distanceStr.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: AppBorderRadius.full,
                          ),
                          child: Text(
                            distanceStr,
                            style: _manrope(12.5, FontWeight.w500, AppColors.warmTextSecondary),
                          ),
                        ),
                      if (partnerLoc != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: AppBorderRadius.full,
                          ),
                          child: Text(
                            isOnline ? 'В сети' : 'Был(а) $timeAgoStr',
                            style: _manrope(
                              12.5,
                              FontWeight.w500,
                              isOnline ? AppColors.warmOnline : AppColors.warmTextSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right_rounded, color: AppColors.warmDotInactive),
```

- [ ] **Step 4: Verify**

Run: `flutter analyze lib/features/home/screens/home_dashboard.dart`
Expected: no errors mentioning `_PartnerCard`.

- [ ] **Step 5: Commit**

No git repo — confirm Step 4 passed and move to Task 5.

---

## Task 5: Restyle `_MomentCard` and add scroll-synced dot pagination

**Files:**
- Modify: `lib/features/home/screens/home_dashboard.dart` — `_HomeDashboardState` fields/`initState`/`dispose` (lines ~39-102), the moments row in `build()` (lines ~279-310), and class `_MomentCard` (lines ~840-972)

**Interfaces:**
- Consumes: `_manrope` helper and `AppColors.warm*` from Tasks 1-2
- Produces: `_HomeDashboardState._momentsScrollController` (`ScrollController`), `_HomeDashboardState._activeMomentDot` (`int`) — internal to this file, not consumed elsewhere

- [ ] **Step 1: Add scroll-tracking state to `_HomeDashboardState`**

Find this exact block:

```dart
class _HomeDashboardState extends ConsumerState<HomeDashboard>
    with TickerProviderStateMixin {
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  final List<_HeartParticle> _particles = [];

  _DashboardMomentData? _quickViewMoment;
```

Replace it with:

```dart
class _HomeDashboardState extends ConsumerState<HomeDashboard>
    with TickerProviderStateMixin {
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  final List<_HeartParticle> _particles = [];

  _DashboardMomentData? _quickViewMoment;

  final ScrollController _momentsScrollController = ScrollController();
  int _activeMomentDot = 0;
```

- [ ] **Step 2: Register the scroll listener in `initState`/`dispose` and add the handler**

Find this exact block:

```dart
    // Auto-generate invite code on registration
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = ref.read(authProvider);
      if (authState.user != null && authState.couple == null) {
        ref.read(authProvider.notifier).createCouple(DateTime.now());
      }
      ref.read(momentsProvider.notifier).fetchMoments();
      _updateMyLocation();
    });
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }
```

Replace it with:

```dart
    _momentsScrollController.addListener(_onMomentsScroll);

    // Auto-generate invite code on registration
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = ref.read(authProvider);
      if (authState.user != null && authState.couple == null) {
        ref.read(authProvider.notifier).createCouple(DateTime.now());
      }
      ref.read(momentsProvider.notifier).fetchMoments();
      _updateMyLocation();
    });
  }

  @override
  void dispose() {
    _heartController.dispose();
    _momentsScrollController.removeListener(_onMomentsScroll);
    _momentsScrollController.dispose();
    super.dispose();
  }

  /// Updates [_activeMomentDot] to match horizontal scroll position of the
  /// "Недавние моменты" row, driving the dot-pagination indicator under it.
  void _onMomentsScroll() {
    if (!_momentsScrollController.hasClients) return;
    final dotCount = ref.read(momentsProvider).moments.take(5).length;
    if (dotCount <= 1) return;

    final maxScroll = _momentsScrollController.position.maxScrollExtent;
    final progress =
        maxScroll <= 0 ? 0.0 : (_momentsScrollController.offset / maxScroll).clamp(0.0, 1.0);
    final newDot = (progress * (dotCount - 1)).round();
    if (newDot != _activeMomentDot) {
      setState(() => _activeMomentDot = newDot);
    }
  }
```

- [ ] **Step 3: Wire the controller into the `ListView` and add the dots row**

Find this exact block:

```dart
                        else
                          SizedBox(
                            height: 260,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              itemCount: momentsState.moments.take(5).length,
                              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                              itemBuilder: (context, index) {
                                final moment = momentsState.moments[index];
                                final parts = moment.description.split('\n');
                                final title = parts.isNotEmpty && parts[0].trim().isNotEmpty ? parts[0] : 'Без описания';
                                final location = moment.locationName ?? 'Неизвестно';
                                final date = DateFormat('d MMM', 'ru').format(moment.createdAt);
                                
                                return _MomentCard(
                                  imageUrl: moment.photoUrl,
                                  title: title,
                                  location: location,
                                  date: date,
                                  onTap: () => _toggleQuickView(
                                    _DashboardMomentData(
                                      imageUrl: moment.photoUrl,
                                      title: title,
                                      location: location,
                                      date: date,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
```

Replace it with:

```dart
                        else ...[
                          SizedBox(
                            height: 260,
                            child: ListView.separated(
                              controller: _momentsScrollController,
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              itemCount: momentsState.moments.take(5).length,
                              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                              itemBuilder: (context, index) {
                                final moment = momentsState.moments[index];
                                final parts = moment.description.split('\n');
                                final title = parts.isNotEmpty && parts[0].trim().isNotEmpty ? parts[0] : 'Без описания';
                                final location = moment.locationName ?? 'Неизвестно';
                                final date = DateFormat('d MMM', 'ru').format(moment.createdAt);
                                
                                return _MomentCard(
                                  imageUrl: moment.photoUrl,
                                  title: title,
                                  location: location,
                                  date: date,
                                  onTap: () => _toggleQuickView(
                                    _DashboardMomentData(
                                      imageUrl: moment.photoUrl,
                                      title: title,
                                      location: location,
                                      date: date,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (momentsState.moments.take(5).length > 1)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  momentsState.moments.take(5).length,
                                  (i) => Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 2),
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i == _activeMomentDot
                                          ? AppColors.warmCoral
                                          : AppColors.warmDotInactive,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
```

- [ ] **Step 4: Replace the whole `_MomentCard` class**

Find this exact block (the entire class, from `class _MomentCard` to its closing brace):

```dart
class _MomentCard extends StatelessWidget {
  const _MomentCard({
    required this.imageUrl,
    required this.title,
    required this.location,
    required this.date,
    this.onTap,
  });

  final String imageUrl;
  final String title;
  final String location;
  final String date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceContainerLowest;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.onSurface;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.tertiary;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.borderLight.withValues(alpha: 0.5);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: AppBorderRadius.xxl,
          border: Border.all(color: borderCol, width: 1),
          boxShadow: [AppShadows.md],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            SizedBox(
              height: 165,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(28),
                      topRight: Radius.circular(28),
                    ),
                    child: imageUrl.startsWith('http')
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: isDark ? AppColors.darkSurface : AppColors.momentCardTint,
                              alignment: Alignment.center,
                              child: const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              color: isDark ? AppColors.darkSurface : AppColors.momentCardTint,
                              alignment: Alignment.center,
                              child: Icon(Icons.photo_rounded,
                                  color: theme.primaryColor, size: 32),
                            ),
                          )
                        : Image.file(
                            File(imageUrl),
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: isDark ? AppColors.darkSurface : AppColors.momentCardTint,
                              alignment: Alignment.center,
                              child: Icon(Icons.photo_rounded,
                                  color: theme.primaryColor, size: 32),
                            ),
                          ),
                  ),
                  // Date tag
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.darkSurface : AppColors.surfaceContainerLowest)
                            .withValues(alpha: 0.9),
                        borderRadius: AppBorderRadius.full,
                      ),
                      child: Text(date,
                          style: AppTypography.labelCaps(isDark ? AppColors.darkTextPrimary : AppColors.onSurface)),
                    ),
                  ),
                ],
              ),
            ),
            // Text content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.cardMoment),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppTypography.cardTitle(textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          size: 13, color: textSecondary),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(location,
                            style: AppTypography.bodySm(textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

Replace it with:

```dart
class _MomentCard extends StatelessWidget {
  const _MomentCard({
    required this.imageUrl,
    required this.title,
    required this.location,
    required this.date,
    this.onTap,
  });

  final String imageUrl;
  final String title;
  final String location;
  final String date;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: imageUrl.startsWith('http')
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 150,
                            height: 150,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 150,
                              height: 150,
                              color: AppColors.warmCream,
                              alignment: Alignment.center,
                              child: const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.warmCoral),
                              ),
                            ),
                            errorWidget: (_, __, ___) => Container(
                              width: 150,
                              height: 150,
                              color: AppColors.warmCream,
                              alignment: Alignment.center,
                              child: const Icon(Icons.photo_rounded, color: AppColors.warmCoral, size: 32),
                            ),
                          )
                        : Image.file(
                            File(imageUrl),
                            width: 150,
                            height: 150,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 150,
                              height: 150,
                              color: AppColors.warmCream,
                              alignment: Alignment.center,
                              child: const Icon(Icons.photo_rounded, color: AppColors.warmCoral, size: 32),
                            ),
                          ),
                  ),
                  // Date tag
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(date, style: _manrope(10, FontWeight.w600, Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: _manrope(13, FontWeight.w700, AppColors.warmTextPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 12, color: AppColors.warmTextSecondary),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    location,
                    style: _manrope(11.5, FontWeight.w500, AppColors.warmTextSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Verify**

Run: `flutter analyze lib/features/home/screens/home_dashboard.dart`
Expected: no errors mentioning `_MomentCard`, `_onMomentsScroll`, or `_momentsScrollController`.

- [ ] **Step 6: Commit**

No git repo — confirm Step 5 passed and move to Task 6.

---

## Task 6: Restyle `_WaitingForPartnerCard` and `_EmptyMomentsCard`

**Files:**
- Modify: `lib/features/home/screens/home_dashboard.dart:1123-1381` (classes `_WaitingForPartnerCard` and `_EmptyMomentsCard`)

**Interfaces:**
- Consumes: `_manrope` helper and `AppColors.warm*` from Tasks 1-2

- [ ] **Step 1: Replace the whole `_WaitingForPartnerCard` class**

Find this exact block (from `class _WaitingForPartnerCard` to its closing brace):

```dart
class _WaitingForPartnerCard extends StatelessWidget {
  const _WaitingForPartnerCard({
    required this.couple,
    required this.onInvitePressed,
  });

  final CoupleModel? couple;
  final VoidCallback onInvitePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final borderDashColor = isDark ? theme.primaryColor.withValues(alpha: 0.4) : const Color(0xFFFFD5D8);
    final cardBgColor = isDark ? AppColors.darkSurfaceElevated : const Color(0xFFFFF7F8);
    final titleColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final subtitleColor = isDark ? AppColors.darkTextSecondary : const Color(0xFF49454F);
    final avatarBgColor = isDark ? AppColors.darkSurface : Colors.white;
    final inviteContainerBg = isDark ? AppColors.darkSurface : Colors.white;
    final inviteBorderColor = isDark ? AppColors.darkBorder : const Color(0xFFE0D9E6);

    return CustomPaint(
      painter: DashedBorderPainter(
        color: borderDashColor,
        strokeWidth: 1.5,
        borderRadius: 28,
        gap: 5,
        dashLength: 8,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: cardBgColor,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            // Question mark avatar with red dot
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: avatarBgColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        offset: const Offset(0, 4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '?',
                      style: GoogleFonts.dmSans(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkTextMuted : const Color(0xFFD0C8D4),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              'Ожидание партнёра...',
              style: GoogleFonts.dmSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 4),
            // Subtitle
            Text(
              'Пригласите партнёра, чтобы начать ваш совместный путь',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: subtitleColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // Button
            ElevatedButton.icon(
              onPressed: onInvitePressed,
              icon: const Text('💌', style: TextStyle(fontSize: 16)),
              label: Text(
                'Пригласить партнёра',
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            // Code row
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                Text(
                  'Поделитесь вашим кодом приглашения: ',
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: subtitleColor,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: inviteContainerBg,
                    border: Border.all(color: inviteBorderColor),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    couple != null ? '#${couple!.inviteCode}' : '#...',
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: titleColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

Replace it with:

```dart
class _WaitingForPartnerCard extends StatelessWidget {
  const _WaitingForPartnerCard({
    required this.couple,
    required this.onInvitePressed,
  });

  final CoupleModel? couple;
  final VoidCallback onInvitePressed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DashedBorderPainter(
        color: AppColors.warmCoral.withValues(alpha: 0.35),
        strokeWidth: 1.5,
        borderRadius: 28,
        gap: 5,
        dashLength: 8,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            // Question mark avatar with red dot
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        offset: const Offset(0, 4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '?',
                      style: _manrope(28, FontWeight.w700, AppColors.warmTextTertiary),
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: AppColors.warmCoral,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              'Ожидание партнёра...',
              style: _manrope(18, FontWeight.w700, AppColors.warmTextPrimary),
            ),
            const SizedBox(height: 4),
            // Subtitle
            Text(
              'Пригласите партнёра, чтобы начать ваш совместный путь',
              style: _manrope(14, FontWeight.w500, AppColors.warmTextSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // Button
            ElevatedButton.icon(
              onPressed: onInvitePressed,
              icon: const Text('💌', style: TextStyle(fontSize: 16)),
              label: Text(
                'Пригласить партнёра',
                style: _manrope(15, FontWeight.w600, Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.warmCoral,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            // Code row
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                Text(
                  'Поделитесь вашим кодом приглашения: ',
                  style: _manrope(12, FontWeight.w500, AppColors.warmTextSecondary),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.warmDotInactive),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    couple != null ? '#${couple!.inviteCode}' : '#...',
                    style: _manrope(12, FontWeight.w700, AppColors.warmTextPrimary,
                        letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Replace the whole `_EmptyMomentsCard` class**

Find this exact block (from `class _EmptyMomentsCard` to its closing brace, which is also the end of the file):

```dart
class _EmptyMomentsCard extends StatelessWidget {
  const _EmptyMomentsCard({required this.onAddPressed});
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBgColor = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF0EBF4);
    final titleColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final subtitleColor = isDark ? AppColors.darkTextSecondary : const Color(0xFF49454F);
    final cameraBgColor = isDark ? AppColors.darkSurface : const Color(0xFFF7F2FA);
    final cameraBorderColor = isDark ? AppColors.darkBorder : const Color(0xFFE8DEF8);
    final cameraIconColor = isDark ? AppColors.darkTextMuted : const Color(0xFF9C8FA0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderCol, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          // Camera/Photo outline icon container
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: cameraBgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cameraBorderColor, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.camera_alt_outlined,
              size: 40,
              color: cameraIconColor,
            ),
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            'Моментов пока нет',
            style: GoogleFonts.dmSans(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 6),
          // Subtitle
          Text(
            'Добавьте ваше первое совместное воспоминание',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: subtitleColor,
            ),
          ),
          const SizedBox(height: 18),
          // Button
          OutlinedButton.icon(
            onPressed: onAddPressed,
            icon: Icon(Icons.add, size: 18, color: theme.primaryColor),
            label: Text(
              'Добавить первый момент',
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                color: theme.primaryColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: theme.primaryColor, width: 1.5),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
```

Replace it with:

```dart
class _EmptyMomentsCard extends StatelessWidget {
  const _EmptyMomentsCard({required this.onAddPressed});
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.warmDotInactive.withValues(alpha: 0.6), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        children: [
          // Camera/Photo outline icon container
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.warmDotInactive.withValues(alpha: 0.6), width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.camera_alt_outlined,
              size: 40,
              color: AppColors.warmTextTertiary,
            ),
          ),
          const SizedBox(height: 16),
          // Title
          Text(
            'Моментов пока нет',
            style: _manrope(18, FontWeight.w700, AppColors.warmTextPrimary),
          ),
          const SizedBox(height: 6),
          // Subtitle
          Text(
            'Добавьте ваше первое совместное воспоминание',
            style: _manrope(14, FontWeight.w500, AppColors.warmTextSecondary),
          ),
          const SizedBox(height: 18),
          // Button
          OutlinedButton.icon(
            onPressed: onAddPressed,
            icon: const Icon(Icons.add, size: 18, color: AppColors.warmCoral),
            label: Text(
              'Добавить первый момент',
              style: _manrope(14, FontWeight.w600, AppColors.warmCoral),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.warmCoral, width: 1.5),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 3: Verify**

Run: `flutter analyze lib/features/home/screens/home_dashboard.dart`
Expected: `No issues found!` — this is the last piece of this file, so all of `home_dashboard.dart` should now be clean.

- [ ] **Step 4: Commit**

No git repo — confirm Step 3 passed and move to Task 7.

---

## Task 7: Restyle the shared bottom navigation

**Files:**
- Modify: `lib/features/home/screens/app_shell.dart` (whole file)

**Interfaces:**
- Consumes: `AppColors.warm*` from Task 1. Does **not** use the `_manrope` helper from Task 2 (that helper is private to `home_dashboard.dart`) — this file gets its own inline `GoogleFonts.manrope(...)` calls.

- [ ] **Step 1: Add the `dart:ui` and `google_fonts` imports**

Find this exact block:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/design_system.dart';
```

Replace it with:

```dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
```

- [ ] **Step 2: Restyle `_StitchBottomNav` — background, blur, border**

Find this exact block:

```dart
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final navBg = isDark ? AppColors.darkSurfaceElevated : AppColors.surfaceContainerLowest;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.borderLight;

    return Container(
      height: AppSpacing.navHeight + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(color: borderCol, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
```

Replace it with:

```dart
  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: AppSpacing.navHeight + MediaQuery.of(context).padding.bottom,
          decoration: const BoxDecoration(
            color: Color(0xEBFBF6F1), // AppColors.warmCream @ 92% opacity
            border: Border(
              top: BorderSide(color: AppColors.warmNavBorder, width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
```

Note the extra indentation and the new `ClipRect`/`BackdropFilter` wrapper — the closing brackets later in the method need to match. That's handled in the next step.

- [ ] **Step 3: Close the new wrapper widgets**

Find this exact block (the end of `_StitchBottomNav.build()`):

```dart
            _NavItem(
              icon: Icons.favorite_rounded,
              label: 'Профиль',
              isActive: currentIndex == 4,
              onTap: () => onTap(4),
            ),
          ],
        ),
      ),
    );
  }
}
```

Replace it with:

```dart
            _NavItem(
              icon: Icons.favorite_rounded,
              label: 'Профиль',
              isActive: currentIndex == 4,
              onTap: () => onTap(4),
            ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Verify indentation compiles (whitespace doesn't matter to the compiler, only bracket matching)**

Run: `flutter analyze lib/features/home/screens/app_shell.dart`
Expected: at this point it will likely still report errors from `_NavItem`/`_CenterFab` referencing `theme`/`isDark` which no longer exist in the outer scope they used to close over incorrectly — that's fine, those are separate classes with their own `build(BuildContext context)` and don't depend on `_StitchBottomNav`'s locals. If instead you see a bracket-mismatch error (e.g. "expected a class member" or "unexpected token"), re-check Steps 2-3 — every `(` / `[` / `{` opened in Step 2 must be closed in Step 3 in reverse order: `Row` children `]`, then `Row(` `)`, then `SafeArea(` `)`, then inner `Container(` `)`, then `BackdropFilter(` `)`, then `ClipRect(` `)`.

- [ ] **Step 5: Restyle `_NavItem`**

Find this exact block:

```dart
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    final color = isActive
        ? theme.primaryColor
        : (isDark ? AppColors.darkTextSecondary : AppColors.onSecondaryContainer);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isActive ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.caption(color).copyWith(
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            // Active dot indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isActive ? 4 : 0,
              height: 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

Replace it with:

```dart
  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.warmCoral : AppColors.warmTextTertiary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isActive ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.manrope(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            // Active dot indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isActive ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.warmCoral,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: Restyle `_CenterFab`**

Find this exact block:

```dart
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.primaryColor;
    final borderCol = isDark ? AppColors.darkSurface : AppColors.surfaceContainerLowest;

    return GestureDetector(
      onTap: onTap,
      child: Transform.translate(
        offset: const Offset(0, -14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.35),
                offset: const Offset(0, 8),
                blurRadius: 16,
                spreadRadius: -4,
              )
            ],
          ),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primaryColor,
              border: Border.all(
                color: borderCol,
                width: 4,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.add_rounded,
              color: theme.colorScheme.onPrimary,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
```

Replace it with:

```dart
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Transform.translate(
        offset: const Offset(0, -22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.warmCoral.withValues(alpha: 0.4),
                offset: const Offset(0, 4),
                blurRadius: 12,
              ),
            ],
          ),
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.warmCoral,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: Verify**

Run: `flutter analyze lib/features/home/screens/app_shell.dart`
Expected: `No issues found!`

- [ ] **Step 8: Commit**

No git repo — confirm Step 7 passed and move to Task 8.

---

## Task 8: Full-project static check and manual visual verification

**Files:** none (verification only)

- [ ] **Step 1: Run the full analyzer**

Run: `flutter analyze`
Expected: `No issues found!` — this confirms no other file in the app was accidentally broken (in particular, that nothing outside `home_dashboard.dart`/`app_shell.dart` references anything that was removed).

- [ ] **Step 2: Launch the app in Chrome**

Run: `flutter run -d chrome --web-port=8765`

Wait for `A Dart VM Service on Chrome is available at: ...` in the output (same pattern used earlier in this project session). Note: this project's `.env` (Supabase keys) must be present at the project root for auth/data to load — it already is, per prior session state.

- [ ] **Step 3: Visually compare against the reference screenshot**

Open the running app in the browser, navigate to (or land on, if already logged in) the home dashboard tab. Compare against `assets/Снимок экрана — 2026-07-09 в 14.19.30.png` (the 1a reference screenshot) and the `id="1a"` mockup in `assets/Soulmate Redesign (standalone).html`. Check specifically:

- Background is cream (`#FBF6F1`), not white/bordeaux
- "Soulmate" header and hamburger icon are dark, not coral/bordeaux
- Counter card has the coral→light-coral diagonal gradient, no decorative circles
- Partner card is flat white with a small green online dot, no gradient
- Moment cards are 150×150 square photos with title/location below, no card border/shadow
- Dot pagination appears under the moment row when there is more than one moment, and the active dot follows horizontal scroll
- Bottom nav background is translucent cream with a soft blur, active tab is coral, center "+" button is a raised coral circle
- Heart button ("Нажми, чтобы напомнить о себе") still works when tapped (particles animate) and is now cream/coral instead of pink/bordeaux
- Tapping a moment card still opens the quick-view overlay, now styled in cream/coral/white
- With no partner linked: the "waiting for partner" dashed card renders in cream/coral tones and the invite code still displays
- With a partner but no moments: the empty-state card renders in cream/coral tones and its button still navigates to the Add Moment tab

- [ ] **Step 4: Stop the app**

Press `q` in the terminal running `flutter run`, or stop the background task if it was launched with `run_in_background`.

- [ ] **Step 5: Commit**

No git repo — this task is verification-only, nothing to commit. If Step 3's checklist reveals a mismatch, go back to the relevant task (2-7) and fix it, then re-run Step 2-3.

---

## Self-Review Notes

- **Spec coverage:** every component listed in the spec's "Компонент за компонентом" section maps to a task — header/scaffold/section-title/heart/quick-view → Task 2; counter card → Task 3; partner card → Task 4; moment card + dot pagination → Task 5; edge states → Task 6; bottom nav → Task 7. The spec's "Новые токены" table is fully covered by Task 1. The "Не входит в объём" section is respected — no task touches `app_drawer.dart`, other screens, or `design_system.dart`'s existing tokens.
- **Placeholder scan:** no TBD/TODO; every step has complete code.
- **Type consistency:** `_manrope` is defined once in Task 2 Step 1 with signature `TextStyle _manrope(double fontSize, FontWeight weight, Color color, {double? letterSpacing, double? height})` and every later call in Tasks 2-6 matches that signature (positional fontSize/weight/color, named letterSpacing/height only where used). `_momentsScrollController` and `_activeMomentDot` are defined in Task 5 Step 1 and consumed only within Task 5 (Steps 2-3) — no other task references them. All new `AppColors.warm*` names used in Tasks 2-7 match exactly what Task 1 defines (`warmCream`, `warmTextPrimary`, `warmTextSecondary`, `warmTextTertiary`, `warmCoral`, `warmCoralLight`, `warmOnline`, `warmDotInactive`, `warmNavBorder`).
