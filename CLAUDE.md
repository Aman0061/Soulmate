# Soulmate — Flutter App for Couples

## Stack
- **Flutter** 3.44.1 / Dart ^3.7.0
- **State**: Riverpod 2.5.0 (`StateNotifier` + `Provider`)
- **Backend**: Supabase Flutter 2.6.0 (auth, DB, realtime, storage)
- **Maps**: Google Maps Flutter
- **Fonts**: Playfair Display (headers) + DM Sans (body)

## Project Structure
```
lib/
├── core/
│   ├── models/          # UserModel, CoupleModel, MomentModel, LocationModel, TimeCapsuleModel
│   ├── providers/       # auth_provider, moments_provider, location_provider, ...
│   ├── services/        # SupabaseService (all DB calls), Env (loads .env)
│   └── theme/           # design_system.dart — AppColors, AppTypography, AppShadows, AppBorderRadius
└── features/
    ├── auth/            # splash, onboarding, login, match, email_verification, couple_setup_flow
    ├── home/            # home_dashboard, app_shell (tab nav), app_drawer
    ├── moments/         # feed, detail, add_moment, share_moment_dialog
    ├── map/             # live_map_screen (Google Maps + Supabase Realtime)
    ├── capsules/        # time_capsules_screen
    ├── wishlist/        # wishlist_screen
    ├── achievements/    # achievements_screen
    ├── anniversaries/   # anniversaries_screen
    ├── stats/           # stats_screen
    └── profile/         # profile, edit_profile, settings
```

## Key Conventions

### State Management
- Providers in `core/providers/`, one file per feature
- State classes use `copyWith` with sentinel pattern for nullable fields
- All DB calls go through `SupabaseService` — never call `Supabase.instance.client` directly in screens

### Design System
Always use design system tokens, never hardcode:
```dart
AppColors.primary          // accent color
AppTypography.cardTitle()  // text styles
AppSpacing.md              // spacing
AppBorderRadius.xxl        // border radius
AppShadows.md              // shadows
```

### Dark Mode
All screens support dark mode — check `Theme.of(context).brightness == Brightness.dark`
and use `AppColors.dark*` variants accordingly.

### Language
UI is in Russian. Error messages in Russian too.

## Common Commands
```bash
flutter analyze          # check for type errors and lints
flutter pub get          # install dependencies
dart format lib/         # auto-format all dart files
flutter run              # run on connected device/emulator
```

## Known Issues (to fix)
1. **Invite code collision** — `supabase_service.dart:131` only 900 possible codes (SOUL-100 to SOUL-999)
2. **Auto-create couple** — `home_dashboard.dart:90` creates couple without asking for start date
3. **No deleteMoment** — `SupabaseService` has no delete method for moments
4. **No pagination** — `fetchMoments()` loads all photos at once, needs `.range()`
5. **Avatars in wrong bucket** — uploaded to `moments` bucket instead of `avatars`

## Supabase Tables
`users`, `couples`, `moments`, `locations`, `time_capsules`, `wishlist`, `moment_comments`

## Environment
`.env` file loaded via `Env.load()` at startup. Contains `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
