import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/location_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/models/models.dart';
import '../../auth/screens/match_screen.dart';
import 'app_shell.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';
import 'package:geolocator/geolocator.dart';

class _DashboardMomentData {
  final String imageUrl;
  final String title;
  final String location;
  final String date;

  const _DashboardMomentData({
    required this.imageUrl,
    required this.title,
    required this.location,
    required this.date,
  });
}

class HomeDashboard extends ConsumerStatefulWidget {
  const HomeDashboard({super.key});

  @override
  ConsumerState<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends ConsumerState<HomeDashboard>
    with TickerProviderStateMixin {
  late AnimationController _heartController;
  late Animation<double> _heartScale;
  final List<_HeartParticle> _particles = [];

  _DashboardMomentData? _quickViewMoment;
  int _currentMomentPage = 0;
  late PageController _momentPageController;

  Future<void> _updateMyLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }
      
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

      final locationState = ref.read(locationProvider);
      final currentStatus = locationState.myLocation?.status ?? UserLocationStatus.moving;
      await ref.read(locationProvider.notifier).updateMyLocation(
        position.latitude,
        position.longitude,
        currentStatus,
      );
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.3)
              .chain(CurveTween(curve: Curves.easeOutBack)),
          weight: 50),
      TweenSequenceItem(
          tween: Tween(begin: 1.3, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 50),
    ]).animate(_heartController);

    _momentPageController = PageController(viewportFraction: 0.48);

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
    _momentPageController.dispose();
    super.dispose();
  }

  void _sendLove() {
    _heartController.forward(from: 0.0);
    final size = MediaQuery.of(context).size;
    final random = math.Random();
    final startX = size.width / 2 + (random.nextDouble() * 40 - 20);
    final startY = size.height * 0.62 + (random.nextDouble() * 20 - 10);

    final particle = _HeartParticle(
      x: startX,
      y: startY,
      amplitude: 15.0 + random.nextDouble() * 30.0,
      frequency: 0.8 + random.nextDouble() * 1.2,
      scale: 0.6 + random.nextDouble() * 0.6,
      angle: (random.nextDouble() * 30 - 15) * (math.pi / 180),
    );
    setState(() {
      _particles.add(particle);
    });
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _particles.remove(particle));
      }
    });
  }

  void _toggleQuickView(_DashboardMomentData moment) {
    setState(() {
      if (_quickViewMoment?.title == moment.title) {
        _quickViewMoment = null;
      } else {
        _quickViewMoment = moment;
      }
    });
  }

  int _daysTogether(DateTime start) =>
      DateTime.now().difference(start).inDays;

  @override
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
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final heartBg = isDark ? AppColors.darkSurfaceElevated : AppColors.momentCardTint;
    final heartBorder = isDark ? AppColors.darkBorder : AppColors.primaryFixed.withValues(alpha: 0.4);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Stack(
        children: [
          // ── Main scrollable content ──
          SafeArea(
            child: CustomScrollView(
              slivers: [
                // ── Top App Bar ──
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.menu_rounded,
                              color: isDark ? Colors.white : const Color(0xFF1D1B20), size: 26),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Scaffold.of(context).openDrawer(),
                        ),
                        const Spacer(),
                        Text(
                          'Soulmate',
                          style: _manrope(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF1D1B20),
                          ),
                        ),
                        const Spacer(),
                        // Current User avatar (tappable to go to Profile)
                        GestureDetector(
                          onTap: () {
                            ref.read(homeTabIndexProvider.notifier).state = 4; // profile tab
                          },
                          child: _AvatarWithBorder(
                            url: authState.user?.avatarUrl ?? '',
                            radius: 18,
                            stripeColor: const Color(0xFFEEDFD7),
                            backgroundColor: const Color(0xFFF7ECE6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // ── Counter Card (dark bg like Stitch) ──
                      _CounterCard(
                        days: days,
                        dateStr: dateStr,
                        isLinked: authState.partner != null,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ── Partner Status Card or Waiting Card ──
                      if (authState.partner != null) ...[
                        _PartnerCard(authState: authState),
                        const SizedBox(height: AppSpacing.md), // Spacing after partner card
                      ] else ...[
                        _WaitingForPartnerCard(
                          couple: authState.couple,
                          onInvitePressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const MatchScreen()),
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      // ── Recent Moments section header ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Недавние моменты',
                            style: _manrope(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : const Color(0xFF1D1B20),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              ref.read(homeTabIndexProvider.notifier).state = 3; // memories tab
                            },
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Все',
                                  style: _manrope(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFF35C38),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Color(0xFFF35C38),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ── Moment Cards Carousel or Empty Moments Card ──
                      if (authState.partner != null) ...[
                        if (momentsState.isLoading && momentsState.moments.isEmpty)
                          const SizedBox(
                            height: 235,
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.primary),
                            ),
                          )
                        else if (momentsState.moments.isEmpty)
                          _EmptyMomentsCard(
                            onAddPressed: () {
                              ref.read(homeTabIndexProvider.notifier).state = 2; // Add Moment tab
                            },
                          )
                        else ...[
                          SizedBox(
                            height: 225,
                            child: PageView.builder(
                              controller: _momentPageController,
                              padEnds: false,
                              clipBehavior: Clip.none,
                              itemCount: momentsState.moments.take(5).length,
                              onPageChanged: (page) {
                                setState(() {
                                  _currentMomentPage = page;
                                });
                              },
                              itemBuilder: (context, index) {
                                final moment = momentsState.moments[index];
                                final parts = moment.description.split('\n');
                                final title = parts.isNotEmpty && parts[0].trim().isNotEmpty ? parts[0] : 'Без описания';
                                final location = moment.locationName ?? 'Неизвестно';
                                final date = DateFormat('d MMM', 'ru').format(moment.createdAt);
                                
                                return Padding(
                                  padding: const EdgeInsets.only(right: 16),
                                  child: _MomentCard(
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
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          // ── Carousel Indicator Dots ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              momentsState.moments.take(5).length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _currentMomentPage == index
                                      ? const Color(0xFFF35C38)
                                      : const Color(0xFFE5DFD9),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ] else ...[
                        _EmptyMomentsCard(
                          onAddPressed: () {
                            AppToast.show(
                              context,
                              'Сначала подключите партнера, чтобы добавлять моменты!',
                              isError: true,
                            );
                          },
                        ),
                      ],

                      const SizedBox(height: 16),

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
                              style: _manrope(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // ── Floating heart particles ──
          ..._particles.map((p) => _HeartParticleWidget(particle: p)),

          // ── Quick View Overlay ──
          if (_quickViewMoment != null) ...[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _quickViewMoment = null),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ),
            Center(
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                tween: Tween(begin: 0.8, end: 1.0),
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: GestureDetector(
                  onTap: () => setState(() => _quickViewMoment = null),
                  child: Container(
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
                    child: ClipRRect(
                      borderRadius: AppBorderRadius.xxl,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: _quickViewMoment!.imageUrl,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  top: 16,
                                  right: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.6),
                                      borderRadius: AppBorderRadius.full,
                                    ),
                                    child: Text(
                                      _quickViewMoment!.date,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _getDayEnding(int days) {
  final int raw = days % 100;
  if (raw >= 11 && raw <= 19) return 'дней';
  final int lastDigit = days % 10;
  if (lastDigit == 1) return 'день';
  if (lastDigit >= 2 && lastDigit <= 4) return 'дня';
  return 'дней';
}

TextStyle _manrope({
  required double fontSize,
  FontWeight fontWeight = FontWeight.w400,
  Color? color,
  double? letterSpacing,
  double? height,
}) {
  return GoogleFonts.manrope(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height != null ? height / fontSize : null,
  );
}

class _StripedPlaceholder extends StatelessWidget {
  final double width;
  final double height;
  final Color stripeColor;
  final Color backgroundColor;

  const _StripedPlaceholder({
    required this.width,
    required this.height,
    this.stripeColor = const Color(0xFFF5EFEB),
    this.backgroundColor = const Color(0xFFFAF1EB),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: backgroundColor,
      child: CustomPaint(
        painter: _StripesPainter(stripeColor: stripeColor),
      ),
    );
  }
}

class _StripesPainter extends CustomPainter {
  final Color stripeColor;
  _StripesPainter({required this.stripeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke;

    final double step = 28.0;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height));
    for (double i = -size.height; i < size.width + size.height; i += step) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// ─── Counter Card ───────────────────────────────────────────
class _CounterCard extends StatelessWidget {
  const _CounterCard({
    required this.days,
    required this.dateStr,
    required this.isLinked,
  });

  final int days;
  final String dateStr;
  final bool isLinked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF35C38), Color(0xFFFE884D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF35C38).withValues(alpha: 0.25),
            offset: const Offset(0, 8),
            blurRadius: 20,
            spreadRadius: -2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'НАШ ПУТЬ',
            style: _manrope(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.85),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                isLinked ? '$days' : '0',
                style: _manrope(
                  fontSize: 54,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 54,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _getDayEnding(isLinked ? days : 0),
                style: _manrope(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (isLinked) ...[
                Text(
                  '❤️ Начало · $dateStr',
                  style: _manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ] else ...[
                Text(
                  'Твоя история начинается сегодня ❤️',
                  style: _manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Partner Status Card ─────────────────────────────────────
class _PartnerCard extends ConsumerWidget {
  const _PartnerCard({required this.authState});

  final AuthState authState;

  bool _checkIsOnline(DateTime? updatedAt) {
    if (updatedAt == null) return false;
    final difference = DateTime.now().toUtc().difference(updatedAt.toUtc());
    return difference.inMinutes.abs() < 5;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    final locationState = ref.watch(locationProvider);
    final partnerLoc = locationState.partnerLocation;
    final myLoc = locationState.myLocation;
    final isOnline = _checkIsOnline(partnerLoc?.updatedAt);

    String distanceStr = '';
    if (myLoc != null && partnerLoc != null) {
      final double distance = Geolocator.distanceBetween(
        myLoc.lat,
        myLoc.lng,
        partnerLoc.lat,
        partnerLoc.lng,
      );
      if (distance < 100) {
        distanceStr = 'рядом с вами';
      } else if (distance < 1000) {
        distanceStr = '${distance.toStringAsFixed(0)} м от вас';
      } else {
        distanceStr = '${(distance / 1000).toStringAsFixed(1)} км от вас';
      }
    }

    String timeAgoStr = '';
    if (partnerLoc != null) {
      final difference = DateTime.now().toUtc().difference(partnerLoc.updatedAt.toUtc());
      final diffMin = difference.inMinutes.abs();
      final diffHour = difference.inHours.abs();
      final diffDay = difference.inDays.abs();

      if (diffMin < 1) {
        timeAgoStr = 'Только что';
      } else if (diffMin < 60) {
        timeAgoStr = '$diffMin мин. назад';
      } else if (diffHour < 24) {
        timeAgoStr = '$diffHour ч. назад';
      } else {
        timeAgoStr = '$diffDay дн. назад';
      }
    }

    String statusText = isOnline ? 'В сети' : (partnerLoc != null ? 'Был(а) $timeAgoStr' : 'Не в сети');
    if (distanceStr.isNotEmpty) {
      statusText += ' · $distanceStr';
    }

    return GestureDetector(
      onTap: () {
        ref.read(homeTabIndexProvider.notifier).state = 1; // Map tab
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              offset: const Offset(0, 4),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                _AvatarWithBorder(
                  url: authState.partner?.avatarUrl ?? '',
                  radius: 28,
                  stripeColor: const Color(0xFFE5E2DA),
                  backgroundColor: const Color(0xFFECEAE2),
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
                        color: cardBg,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    authState.partner?.name ?? 'Партнёр',
                    style: _manrope(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusText,
                    style: _manrope(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? AppColors.darkTextMuted : const Color(0xFFB1AD9E),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Moment Card ─────────────────────────────────────────────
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

    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    final bool hasPhoto = imageUrl.isNotEmpty && imageUrl != 'milestone';

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 170,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(23),
                  child: hasPhoto
                      ? (imageUrl.startsWith('http')
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: isDark ? AppColors.darkSurface : const Color(0xFFFAF2ED),
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                ),
                              ),
                              errorWidget: (_, __, ___) => _StripedPlaceholder(
                                width: double.infinity,
                                height: double.infinity,
                                stripeColor: const Color(0xFFF6ECE6),
                                backgroundColor: const Color(0xFFFAF2ED),
                              ),
                            )
                          : Image.file(
                              File(imageUrl),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _StripedPlaceholder(
                                width: double.infinity,
                                height: double.infinity,
                                stripeColor: const Color(0xFFF6ECE6),
                                backgroundColor: const Color(0xFFFAF2ED),
                              ),
                            ))
                      : _StripedPlaceholder(
                          width: double.infinity,
                          height: double.infinity,
                          stripeColor: const Color(0xFFF6ECE6),
                          backgroundColor: const Color(0xFFFAF2ED),
                        ),
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      date,
                      style: _manrope(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              title,
              style: _manrope(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 13,
                  color: Color(0xFFF35C38),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    location,
                    style: _manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Shared Avatar Widget ─────────────────────────────────────
class _AvatarWithBorder extends StatelessWidget {
  const _AvatarWithBorder({
    required this.url,
    required this.radius,
    this.stripeColor = const Color(0xFFF5EFEB),
    this.backgroundColor = const Color(0xFFFAF1EB),
  });

  final String url;
  final double radius;
  final Color stripeColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.surfaceContainerLowest, width: 2),
        boxShadow: [AppShadows.sm],
      ),
      child: ClipOval(
        child: url.isNotEmpty
            ? Image.network(url, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(theme, isDark))
            : _placeholder(theme, isDark),
      ),
    );
  }

  Widget _placeholder(ThemeData theme, bool isDark) => isDark
      ? Container(
          color: AppColors.darkSurface,
          alignment: Alignment.center,
          child: Icon(Icons.person_rounded, color: theme.primaryColor, size: 20),
        )
      : _StripedPlaceholder(
          width: radius * 2,
          height: radius * 2,
          stripeColor: stripeColor,
          backgroundColor: backgroundColor,
        );
}

// ─── Heart Particle ───────────────────────────────────────────
class _HeartParticle {
  static int _counter = 0;
  final String id;
  final double x;
  final double y;
  final double amplitude;
  final double frequency;
  final double scale;
  final double angle;

  _HeartParticle({
    required this.x,
    required this.y,
    required this.amplitude,
    required this.frequency,
    required this.scale,
    required this.angle,
  }) : id = '${_counter++}_${DateTime.now().microsecondsSinceEpoch}';
}

class _HeartParticleWidget extends StatelessWidget {
  const _HeartParticleWidget({required this.particle});

  final _HeartParticle particle;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(particle.id),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1200),
      builder: (context, v, child) {
        final opacity = (1.0 - v).clamp(0.0, 1.0);
        final horizontalDisplacement = math.sin(v * math.pi * particle.frequency) * particle.amplitude;
        final drift = v * particle.amplitude * 0.3;
        final xPos = particle.x + horizontalDisplacement + drift - 16;
        final yPos = particle.y - v * 280 - 16;

        return Positioned(
          left: xPos,
          top: yPos,
          child: Opacity(
            opacity: opacity,
            child: Transform.rotate(
              angle: particle.angle + math.sin(v * math.pi) * 0.1,
              child: Transform.scale(
                scale: particle.scale * (v < 0.2 ? (v / 0.2) : 1.0),
                child: const Text('❤️', style: TextStyle(fontSize: 28)),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Dashed Border Painter ───────────────────────────────────────────
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dashLength;
  final double borderRadius;

  DashedBorderPainter({
    this.color = const Color(0xFFFF9EA6),
    this.strokeWidth = 1.5,
    this.gap = 4.0,
    this.dashLength = 6.0,
    this.borderRadius = 28.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(borderRadius),
      ));

    final dashPath = Path();
    double distance = 0.0;
    for (final metric in path.computeMetrics()) {
      while (distance < metric.length) {
        dashPath.addPath(
          metric.extractPath(distance, distance + dashLength),
          Offset.zero,
        );
        distance += dashLength + gap;
      }
    }
    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) =>
      color != oldDelegate.color ||
      strokeWidth != oldDelegate.strokeWidth ||
      gap != oldDelegate.gap ||
      dashLength != oldDelegate.dashLength ||
      borderRadius != oldDelegate.borderRadius;
}

// ─── Waiting For Partner Card ────────────────────────────────────────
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

    final borderDashColor = isDark ? const Color(0xFFF35C38).withValues(alpha: 0.4) : const Color(0xFFFDECE5);
    final cardBgColor = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final titleColor = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final subtitleColor = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final avatarBgColor = isDark ? const Color(0xFFF35C38).withValues(alpha: 0.08) : const Color(0xFFFDECE5);
    final inviteContainerBg = isDark ? AppColors.darkSurface : const Color(0xFFFAF0EB);
    final inviteBorderColor = isDark ? AppColors.darkBorder : const Color(0xFFFDECE5);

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
                  child: const Center(
                    child: Icon(
                      Icons.person_add_alt_1_rounded,
                      color: Color(0xFFF35C38),
                      size: 28,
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
                      color: Color(0xFFF35C38),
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
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 6),
            // Subtitle
            Text(
              'Пригласите партнёра, чтобы начать ваш совместный путь',
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: subtitleColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            // Button
            ElevatedButton.icon(
              onPressed: onInvitePressed,
              icon: const Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
              label: Text(
                'Пригласить партнёра',
                style: GoogleFonts.manrope(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF35C38),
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
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: inviteContainerBg,
                    border: Border.all(color: inviteBorderColor, width: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    couple != null ? '#${couple!.inviteCode}' : '#...',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFF35C38),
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

// ─── Empty Moments Card ──────────────────────────────────────────────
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
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 6),
          // Subtitle
          Text(
            'Добавьте ваше первое совместное воспоминание',
            style: GoogleFonts.manrope(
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
              style: GoogleFonts.manrope(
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
