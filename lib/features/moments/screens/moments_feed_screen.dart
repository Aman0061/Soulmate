import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/models/models.dart';
import 'package:intl/intl.dart';
import 'moment_detail_screen.dart';
import '../../home/screens/app_shell.dart';

class _StripedColorSet {
  final Color stripe;
  final Color background;
  const _StripedColorSet(this.stripe, this.background);
}

const List<_StripedColorSet> _stripedColorSets = [
  _StripedColorSet(Color(0xFFF5EFEB), Color(0xFFFAF1EB)), // Beige/Pink
  _StripedColorSet(Color(0xFFEEDFD7), Color(0xFFF7ECE6)), // Peach
  _StripedColorSet(Color(0xFFF0E4F3), Color(0xFFFAF2FB)), // Light Purple
  _StripedColorSet(Color(0xFFE4ECF5), Color(0xFFF2F8FB)), // Light Blue
];

class _StripedPlaceholder extends StatelessWidget {
  final double width;
  final double height;
  final Color stripeColor;
  final Color backgroundColor;

  const _StripedPlaceholder({
    required this.width,
    required this.height,
    required this.stripeColor,
    required this.backgroundColor,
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

class MomentsFeedScreen extends ConsumerStatefulWidget {
  const MomentsFeedScreen({super.key});

  @override
  ConsumerState<MomentsFeedScreen> createState() => _MomentsFeedScreenState();
}

class _MomentsFeedScreenState extends ConsumerState<MomentsFeedScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final nearBottom = _scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300;
    if (nearBottom) {
      ref.read(momentsProvider.notifier).loadMoreMoments();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final momentsState = ref.watch(momentsProvider);
    final authState = ref.watch(authProvider);

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.menu_rounded,
              color: isDark ? Colors.white : const Color(0xFF1D1B20), size: 26),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
        title: Text(
          'Soulmate',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : const Color(0xFF1D1B20),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: GestureDetector(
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
          ),
        ],
      ),
      body: momentsState.error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Ошибка загрузки воспоминаний:',
                      style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 16, color: textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      momentsState.error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(color: Colors.red, fontSize: 14),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => ref.read(momentsProvider.notifier).fetchMoments(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          : momentsState.isLoading && momentsState.moments.isEmpty
              ? Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor))
              : momentsState.moments.isEmpty
                  ? _buildEmptyState(context, textPrimary, textSecondary, isDark)
              : RefreshIndicator(
                  onRefresh: () => ref.read(momentsProvider.notifier).fetchMoments(),
                  color: Theme.of(context).primaryColor,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Screen Header matching screenshot
                        Text(
                          'Моменты',
                          style: GoogleFonts.manrope(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ваши совместные моменты',
                          style: GoogleFonts.manrope(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Two Column Grid
                        _buildMasonryGrid(context, ref, momentsState.moments, authState),

                        if (momentsState.isLoadingMore)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: CircularProgressIndicator(color: Theme.of(context).primaryColor),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildMasonryGrid(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> moments,
    AuthState authState,
  ) {
    final leftColumnCards = <Widget>[];
    final rightColumnCards = <Widget>[];

    for (int i = 0; i < moments.length; i++) {
      final moment = moments[i];

      // Extract title and description
      final parts = moment.description.split('\n');
      final title = parts.isNotEmpty ? parts[0] : 'Момент';
      final description = parts.length > 1 ? parts.sublist(1).join('\n') : '';
      final dateStr = DateFormat('d MMMM yyyy', 'ru').format(moment.createdAt);

      final colorSet = _stripedColorSets[i % _stripedColorSets.length];
      final isMilestone = moment.photoUrl == 'milestone';

      final card = isMilestone
          ? _MilestoneMomentCard(
              moment: moment,
              title: title,
              description: description,
              dateStr: dateStr,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MomentDetailScreen(
                      moments: moments.cast<MomentModel>(),
                      initialIndex: i,
                    ),
                  ),
                );
              },
            )
          : _ImageMomentCard(
              moment: moment,
              title: title,
              description: description,
              dateStr: dateStr,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MomentDetailScreen(
                      moments: moments.cast<MomentModel>(),
                      initialIndex: i,
                    ),
                  ),
                );
              },
              stripeColor: colorSet.stripe,
              backgroundColor: colorSet.background,
            );

      if (i % 2 == 0) {
        leftColumnCards.add(card);
      } else {
        rightColumnCards.add(card);
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: leftColumnCards,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: rightColumnCards,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, Color textPrimary, Color textSecondary, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📸', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              'Воспоминаний пока нет',
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Ваша совместная лента пуста. Нажмите кнопку «+» ниже, чтобы сохранить первое воспоминание вместе.',
              style: GoogleFonts.manrope(
                fontSize: 14,
                color: textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageMomentCard extends StatelessWidget {
  final dynamic moment;
  final String title;
  final String description;
  final String dateStr;
  final VoidCallback onTap;
  final Color stripeColor;
  final Color backgroundColor;

  const _ImageMomentCard({
    required this.moment,
    required this.title,
    required this.description,
    required this.dateStr,
    required this.onTap,
    required this.stripeColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    final bool hasPhoto = moment.photoUrl.isNotEmpty && moment.photoUrl != 'milestone';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image / Striped Fallback -- sized to the cover photo's real
            // aspect ratio (recorded at upload time) so BoxFit.cover never
            // has to crop anything; legacy moments with no recorded
            // dimensions fall back to a portrait-ish default.
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(23),
                topRight: Radius.circular(23),
              ),
              child: AspectRatio(
                aspectRatio: (moment.coverAspectRatio as double?) ?? (4 / 5),
                child: hasPhoto
                    ? (moment.photoUrl.startsWith('http')
                        ? CachedNetworkImage(
                            imageUrl: moment.photoUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: isDark ? AppColors.darkSurface : backgroundColor,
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
                              stripeColor: stripeColor,
                              backgroundColor: backgroundColor,
                            ),
                          )
                        : Image.file(
                            File(moment.photoUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _StripedPlaceholder(
                              width: double.infinity,
                              height: double.infinity,
                              stripeColor: stripeColor,
                              backgroundColor: backgroundColor,
                            ),
                          ))
                    : _StripedPlaceholder(
                        width: double.infinity,
                        height: double.infinity,
                        stripeColor: stripeColor,
                        backgroundColor: backgroundColor,
                      ),
              ),
            ),
            // Text Details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          dateStr,
                          style: GoogleFonts.manrope(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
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

class _MilestoneMomentCard extends StatelessWidget {
  final dynamic moment;
  final String title;
  final String description;
  final String dateStr;
  final VoidCallback onTap;

  const _MilestoneMomentCard({
    required this.moment,
    required this.title,
    required this.description,
    required this.dateStr,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    final bg = isDark ? const Color(0xFF2C1B20) : primaryColor.withValues(alpha: 0.05);
    final border = isDark ? const Color(0xFF8B0E2E) : primaryColor.withValues(alpha: 0.25);
    final textPrimary = isDark ? AppColors.darkTextPrimary : primaryColor;
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF4B5563);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border, width: isDark ? 1.0 : 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              offset: const Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.favorite_rounded,
                  color: primaryColor,
                  size: 20,
                ),
                const Spacer(),
                Icon(
                  Icons.more_horiz_rounded,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.neutral500,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: GoogleFonts.manrope(
                fontSize: 13,
                height: 1.4,
                color: textSecondary,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 13,
                  color: textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dateStr,
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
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
