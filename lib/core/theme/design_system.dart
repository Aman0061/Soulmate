import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────
// COLORS — exact tokens from Google Stitch
// "Duo Moments & Map" project design system
// ─────────────────────────────────────────────
class AppColors {
  // Primary
  static const Color primary = Color(0xFFB9003C);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFE5104F);
  static const Color onPrimaryContainer = Color(0xFFFFFBFF);
  static const Color primaryFixed = Color(0xFFFFDADB);
  static const Color primaryFixedDim = Color(0xFFFFB2B8);
  static const Color onPrimaryFixed = Color(0xFF40000F);
  static const Color onPrimaryFixedVariant = Color(0xFF91002D);
  static const Color inversePrimary = Color(0xFFFFB2B8);

  // Secondary (Neutral Gray based instead of lavender)
  static const Color secondary = Color(0xFF4B5563);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFF3F4F6);
  static const Color onSecondaryContainer = Color(0xFF4B5563);
  static const Color secondaryFixed = Color(0xFFF3F4F6);
  static const Color secondaryFixedDim = Color(0xFFE5E7EB);
  static const Color onSecondaryFixed = Color(0xFF111827);
  static const Color onSecondaryFixedVariant = Color(0xFF374151);

  // Tertiary (Cool/Warm Gray based instead of lavender-tinted)
  static const Color tertiary = Color(0xFF6B7280);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFFF3F4F6);
  static const Color onTertiaryContainer = Color(0xFF1F2937);
  static const Color tertiaryFixed = Color(0xFFF3F4F6);
  static const Color tertiaryFixedDim = Color(0xFFE5E7EB);
  static const Color onTertiaryFixed = Color(0xFF111827);
  static const Color onTertiaryFixedVariant = Color(0xFF374151);

  // Surface & Background (Pure white & clean greys)
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDim = Color(0xFFF1F3F5);
  static const Color surfaceBright = Color(0xFFFFFFFF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF8F9FA);
  static const Color surfaceContainer = Color(0xFFF1F3F5);
  static const Color surfaceContainerHigh = Color(0xFFE9ECEF);
  static const Color surfaceContainerHighest = Color(0xFFDEE2E6);
  static const Color onSurface = Color(0xFF1F2937);
  static const Color onSurfaceVariant = Color(0xFF4B5563);
  static const Color inverseSurface = Color(0xFF111827);
  static const Color inverseOnSurface = Color(0xFFF9FAFB);
  static const Color surfaceTint = Color(0xFFBE003E);
  static const Color surfaceVariant = Color(0xFFF3F4F6);

  // Background
  static const Color background = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF1F2937);

  // Error
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color errorAlert = Color(0xFFEF4444);

  // Custom brand tokens
  static const Color momentCardTint = Color(0xFFFFF5F7);
  static const Color successOnline = Color(0xFF22C55E);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color surfaceDark = Color(0xFF13131F);
  static const Color outline = Color(0xFF9B7F82);
  static const Color outlineVariant = Color(0xFFE5BDBF);

  // Convenience aliases (for legacy code)
  static const Color primary500 = primary;
  static const Color primary50 = momentCardTint;
  static const Color momentCard = momentCardTint; // legacy alias
  static const Color primary100 = Color(0xFFFFDADB); // primaryFixed
  static const Color primary200 = Color(0xFFFFB2B8); // primaryFixedDim
  static const Color primary300 = Color(0xFFFF93AD);
  static const Color primary600 = Color(0xFF91002D); // onPrimaryFixedVariant
  static const Color primary700 = Color(0xFF40000F); // onPrimaryFixed
  // Neutral scale aliases
  static const Color neutral0   = Color(0xFFFFFFFF);
  static const Color neutral50  = Color(0xFFF9FAFB);
  static const Color neutral100 = borderLight;
  static const Color neutral200 = Color(0xFFE5E7EB);
  static const Color neutral300 = Color(0xFFD1D5DB);
  static const Color neutral400 = Color(0xFF9CA3AF); // onSurfaceVariant
  static const Color neutral500 = Color(0xFF6B7280); // secondary
  static const Color neutral600 = Color(0xFF4B5563);
  static const Color neutral700 = Color(0xFF374151);
  static const Color neutral800 = Color(0xFF1F2937);
  static const Color neutral900 = surfaceDark;
  // Light/Dark surface aliases
  static const Color lightBackground = background;
  static const Color lightSurface = surfaceContainerLowest;
  static const Color lightBorder = borderLight;
  static const Color lightTextPrimary = onBackground;
  static const Color lightTextSecondary = onSurfaceVariant;
  static const Color lightTextMuted = secondary;
  static const Color darkBackground = surfaceDark;
  static const Color darkSurface = Color(0xFF1E1E2E);
  static const Color darkSurfaceElevated = Color(0xFF252538);
  static const Color darkBorder = Color(0xFF25253A);
  static const Color darkTextPrimary = Color(0xFFF9F9FB);
  static const Color darkTextSecondary = Color(0xFFA0A0B0);
  static const Color darkTextMuted = Color(0xFF55556A);
}

// ─────────────────────────────────────────────
// SPACING — 4px base grid from Stitch tokens
// ─────────────────────────────────────────────
class AppSpacing {
  static const double xs = 4.0;    // unit
  static const double sm = 8.0;
  static const double md = 16.0;   // gutter-mobile
  static const double lg = 24.0;   // gutter-desktop
  static const double xl = 32.0;

  static const double cardMoment = 16.0;
  static const double cardPartner = 20.0;
  static const double cardCounter = 24.0;
  static const double navHeight = 80.0;

  // Legacy aliases
  static const double s1 = xs;
  static const double s2 = sm;
  static const double s3 = 12.0;
  static const double s4 = md;
  static const double s5 = 20.0;
  static const double s6 = lg;
  static const double s7 = 28.0;
  static const double s8 = xl;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double s16 = 64.0;
  static const double s20 = navHeight;
  static const double s24 = 96.0;
}

// ─────────────────────────────────────────────
// BORDER RADIUS — Stitch shape tokens
// ─────────────────────────────────────────────
class AppBorderRadius {
  static const BorderRadius none = BorderRadius.zero;
  static final BorderRadius xs = BorderRadius.circular(4.0);
  static final BorderRadius sm = BorderRadius.circular(8.0);   // inputs
  static final BorderRadius md = BorderRadius.circular(12.0);
  static final BorderRadius lg = BorderRadius.circular(16.0);  // buttons
  static final BorderRadius xl = BorderRadius.circular(20.0);  // images in cards
  static final BorderRadius xxl = BorderRadius.circular(28.0); // cards ← KEY
  static final BorderRadius full = BorderRadius.circular(9999.0); // pill buttons
}

// ─────────────────────────────────────────────
// SHADOWS — Stitch elevation system
// ─────────────────────────────────────────────
class AppShadows {
  static final BoxShadow none = const BoxShadow(color: Colors.transparent);

  static final BoxShadow sm = BoxShadow(
    color: Colors.black.withValues(alpha: 0.06),
    offset: const Offset(0, 1),
    blurRadius: 4,
    spreadRadius: 0,
  );

  static final BoxShadow md = BoxShadow(
    color: Colors.black.withValues(alpha: 0.08),
    offset: const Offset(0, 4),
    blurRadius: 12,
    spreadRadius: 0,
  );

  static final BoxShadow lg = BoxShadow(
    color: Colors.black.withValues(alpha: 0.10),
    offset: const Offset(0, 8),
    blurRadius: 24,
    spreadRadius: -2,
  );

  static final BoxShadow xl = BoxShadow(
    color: Colors.black.withValues(alpha: 0.13),
    offset: const Offset(0, 16),
    blurRadius: 40,
    spreadRadius: -4,
  );

  /// Signature "heart glow" — used on primary buttons and FAB
  /// Matches Stitch: `0 8px 16px -4px rgba(185, 0, 60, 0.35)`
  static final BoxShadow heart = BoxShadow(
    color: const Color(0xFFB9003C).withValues(alpha: 0.35),
    offset: const Offset(0, 8),
    blurRadius: 16,
    spreadRadius: -4,
  );
}

// ─────────────────────────────────────────────
// TYPOGRAPHY — Playfair Display + DM Sans
// Exact scale from Stitch design tokens
// ─────────────────────────────────────────────
class AppTypography {
  static TextStyle _playfair({
    required double fontSize,
    required double lineHeight,
    double letterSpacing = 0,
    FontWeight fontWeight = FontWeight.w700,
    required Color color,
  }) {
    return GoogleFonts.playfairDisplay(
      fontSize: fontSize,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static TextStyle _dmSans({
    required double fontSize,
    required double lineHeight,
    double letterSpacing = 0,
    FontWeight fontWeight = FontWeight.w400,
    required Color color,
  }) {
    return GoogleFonts.dmSans(
      fontSize: fontSize,
      height: lineHeight / fontSize,
      letterSpacing: letterSpacing,
      fontWeight: fontWeight,
      color: color,
    );
  }

  // ── Named styles from Stitch ──

  /// 48px / 56px / -1.0 / Bold — for big hero moments
  static TextStyle displayHero(Color color) => _playfair(
    fontSize: 48, lineHeight: 56, letterSpacing: -1.0, color: color);

  /// 32px / 40px / -0.5 / Bold — mobile page titles
  static TextStyle displayHeroMobile(Color color) => _playfair(
    fontSize: 32, lineHeight: 40, letterSpacing: -0.5, color: color);

  /// 38px / 44px / -0.8 / Bold
  static TextStyle displayTitle(Color color) => _playfair(
    fontSize: 38, lineHeight: 44, letterSpacing: -0.8, color: color);

  /// 30px / 36px / -0.5 / SemiBold
  static TextStyle sectionTitle(Color color) => _playfair(
    fontSize: 30, lineHeight: 36, letterSpacing: -0.5,
    fontWeight: FontWeight.w600, color: color);

  /// 48px / 48px / -1.0 / Bold — counter display (days together)
  static TextStyle counterDisplay(Color color) => _playfair(
    fontSize: 48, lineHeight: 48, letterSpacing: -1.0, color: color);

  /// 20px / 26px / -0.2 / SemiBold — card titles
  static TextStyle cardTitle(Color color) => _dmSans(
    fontSize: 20, lineHeight: 26, letterSpacing: -0.2,
    fontWeight: FontWeight.w600, color: color);

  /// 17px / 24px — body large
  static TextStyle bodyLg(Color color) => _dmSans(
    fontSize: 17, lineHeight: 24, color: color);

  /// 15px / 22px — body medium
  static TextStyle bodyMd(Color color) => _dmSans(
    fontSize: 15, lineHeight: 22, color: color);

  /// 13px / 18px / 0.1 — body small
  static TextStyle bodySm(Color color) => _dmSans(
    fontSize: 13, lineHeight: 18, letterSpacing: 0.1, color: color);

  /// 13px / 16px / 0.3 / SemiBold — uppercase label caps
  static TextStyle labelCaps(Color color) => _dmSans(
    fontSize: 13, lineHeight: 16, letterSpacing: 0.3,
    fontWeight: FontWeight.w600, color: color);

  /// 11px / 14px / 0.2 — captions
  static TextStyle caption(Color color) => _dmSans(
    fontSize: 11, lineHeight: 14, letterSpacing: 0.2, color: color);

  // ── TextTheme for ThemeData ──
  static TextTheme textTheme(Color color) {
    return TextTheme(
      displayLarge: displayHero(color),
      displayMedium: displayTitle(color),
      displaySmall: sectionTitle(color),
      headlineLarge: displayHeroMobile(color),
      headlineMedium: cardTitle(color),
      bodyLarge: bodyLg(color),
      bodyMedium: bodyMd(color),
      bodySmall: bodySm(color),
      labelLarge: labelCaps(color),
      labelSmall: caption(color),
    );
  }
}

// ─────────────────────────────────────────────
// THEMES
// ─────────────────────────────────────────────
class AppThemes {
  static ThemeData lightTheme(Color accentColor) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: accentColor,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.light(
        primary: accentColor,
        onPrimary: AppColors.onPrimary,
        primaryContainer: accentColor,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        error: AppColors.error,
        onError: AppColors.onError,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      textTheme: AppTypography.textTheme(AppColors.onBackground),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: AppColors.onPrimary,
          shape: const StadiumBorder(),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: AppTypography.labelCaps(AppColors.onPrimary),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.neutral50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: AppBorderRadius.sm,
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppBorderRadius.sm,
          borderSide: const BorderSide(color: AppColors.borderLight, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppBorderRadius.sm,
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
      ),
    );
  }

  static ThemeData darkTheme(Color accentColor) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: accentColor,
      scaffoldBackgroundColor: AppColors.surfaceDark,
      colorScheme: ColorScheme.dark(
        primary: accentColor,
        onPrimary: AppColors.onPrimaryFixed,
        primaryContainer: AppColors.onPrimaryFixedVariant,
        secondary: AppColors.secondaryFixedDim,
        surface: AppColors.surfaceDark,
        onSurface: const Color(0xFFF1EFFF),
        error: const Color(0xFFFFB4AB),
        outline: const Color(0xFF9F7F82),
      ),
      textTheme: AppTypography.textTheme(const Color(0xFFF1EFFF)),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: Color(0xFFF1EFFF),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF2E2F43),
        thickness: 1,
      ),
    );
  }
}

// ─────────────────────────────────────────────
// AppAvatar — Shared Avatar Widget with error fallback
// ─────────────────────────────────────────────
class AppAvatar extends StatelessWidget {
  final String? url;
  final double radius;
  final String? fallbackLetter;

  const AppAvatar({
    super.key,
    this.url,
    required this.radius,
    this.fallbackLetter,
  });

  @override
  Widget build(BuildContext context) {
    final hasUrl = url != null && url!.trim().isNotEmpty;
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceDim,
        border: Border.all(
          color: AppColors.surfaceContainerLowest,
          width: 1.5,
        ),
      ),
      child: ClipOval(
        child: hasUrl
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
              )
            : _buildPlaceholder(),
      ),
    );
  }

  Widget _buildPlaceholder() {
    if (fallbackLetter != null && fallbackLetter!.isNotEmpty) {
      return Container(
        color: AppColors.momentCardTint,
        alignment: Alignment.center,
        child: Text(
          fallbackLetter![0].toUpperCase(),
          style: TextStyle(
            color: AppColors.primary,
            fontSize: radius * 0.9,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    return Container(
      color: AppColors.momentCardTint,
      alignment: Alignment.center,
      child: Icon(
        Icons.person_rounded,
        color: AppColors.primary,
        size: radius * 1.1,
      ),
    );
  }
}

class AppToast {
  static OverlayEntry? _currentEntry;

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    IconData? icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    dismiss();

    final overlay = Overlay.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (context) {
        return _TopToastWidget(
          message: message,
          isError: isError,
          icon: icon,
          isDark: isDark,
          duration: duration,
          onDismiss: () {
            if (entry != null) {
              try {
                entry.remove();
              } catch (_) {}
              if (_currentEntry == entry) {
                _currentEntry = null;
              }
            }
          },
        );
      },
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    if (_currentEntry != null) {
      try {
        _currentEntry!.remove();
      } catch (_) {}
      _currentEntry = null;
    }
  }
}

class _TopToastWidget extends StatefulWidget {
  final String message;
  final bool isError;
  final IconData? icon;
  final bool isDark;
  final VoidCallback onDismiss;
  final Duration duration;

  const _TopToastWidget({
    required this.message,
    required this.isError,
    this.icon,
    required this.isDark,
    required this.onDismiss,
    required this.duration,
  });

  @override
  State<_TopToastWidget> createState() => _TopToastWidgetState();
}

class _TopToastWidgetState extends State<_TopToastWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    _controller.forward();

    Future.delayed(widget.duration, () {
      if (mounted) {
        _controller.reverse().then((_) {
          widget.onDismiss();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final defaultIcon = widget.isError 
        ? Icons.error_outline_rounded 
        : Icons.check_circle_outline_rounded;
    final iconColor = widget.isError ? AppColors.errorAlert : AppColors.primary;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: SlideTransition(
            position: _slideAnimation,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: widget.isDark ? AppColors.darkSurfaceElevated : Colors.white,
                    borderRadius: AppBorderRadius.lg,
                    border: Border.all(
                      color: widget.isError 
                          ? AppColors.errorAlert 
                          : (widget.isDark ? AppColors.darkBorder : AppColors.lightBorder),
                      width: 1.5,
                    ),
                    boxShadow: [AppShadows.lg],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.icon ?? defaultIcon,
                        color: iconColor,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: TextStyle(
                            fontFamily: 'DM Sans',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: widget.isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
