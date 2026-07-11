import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/services/supabase_service.dart';
import 'share_moment_dialog.dart';

// ─────────────────────────────────────────────────────────────
// MomentDetailScreen — swipeable PageView of all moments
// ─────────────────────────────────────────────────────────────
class MomentDetailScreen extends ConsumerStatefulWidget {
  /// All moments to swipe through.
  final List<MomentModel> moments;

  /// Index of the moment the user tapped on.
  final int initialIndex;

  const MomentDetailScreen({
    super.key,
    required this.moments,
    required this.initialIndex,
  });

  /// Convenience constructor for a single moment (wraps it in a list).
  factory MomentDetailScreen.single({Key? key, required MomentModel moment}) {
    return MomentDetailScreen(
      key: key,
      moments: [moment],
      initialIndex: 0,
    );
  }

  @override
  ConsumerState<MomentDetailScreen> createState() =>
      _MomentDetailScreenState();
}

class _MomentDetailScreenState extends ConsumerState<MomentDetailScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  late List<MomentModel> _moments;

  // Per-moment state keyed by moment.id
  final Map<String, List<CommentItemData>> _commentsMap = {};
  final Map<String, bool> _lovedMap = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _moments = List.from(widget.moments);

    // Load initial moment comments after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadComments(_moments[_currentIndex].id);
      
      setState(() {
        for (final m in _moments) {
          _lovedMap[m.id] ??= false;
        }
      });
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadComments(String momentId) async {
    try {
      final comments = await ref.read(supabaseServiceProvider).fetchComments(momentId);
      if (mounted) {
        setState(() {
          _commentsMap[momentId] = comments;
        });
      }
    } catch (e) {
      // fail silently
    }
  }

  Future<void> _addComment(MomentModel moment, String text, AuthState authState) async {
    if (text.trim().isEmpty) return;
    
    final authorId = authState.user?.id;
    if (authorId == null) return;

    try {
      final newComment = await ref.read(supabaseServiceProvider).addComment(
        momentId: moment.id,
        authorId: authorId,
        text: text.trim(),
      );
      if (!mounted) return;
      setState(() {
        final currentComments = _commentsMap[moment.id] ?? [];
        _commentsMap[moment.id] = [...currentComments, newComment];
      });
      FocusScope.of(context).unfocus();
      AppToast.show(context, 'Комментарий опубликован! 💬');
    } catch (e) {
      if (!mounted) return;
      AppToast.show(context, 'Не удалось отправить комментарий: $e', isError: true);
    }
  }

  void _toggleLove(MomentModel moment, AuthState authState) {
    setState(() {
      _lovedMap[moment.id] = !(_lovedMap[moment.id] ?? false);
    });
    if (_lovedMap[moment.id] == true) {
      AppToast.show(
        context,
        'Любовь отправлена ${authState.partner?.name ?? "половинке"}! ❤️',
        icon: Icons.favorite_rounded,
      );
    }
  }

  void _showOptionsSheet(BuildContext context, MomentModel moment) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final isAuthor = moment.authorId == ref.read(authProvider).user?.id;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        padding: const EdgeInsets.only(top: 12, bottom: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: textSecondary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.bookmark_border_rounded, color: textPrimary),
              title: Text(
                'Сделать обложкой',
                style: GoogleFonts.manrope(color: textPrimary, fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.pop(ctx);
                AppToast.show(context, 'Установлено в качестве обложки');
              },
            ),
            ListTile(
              leading: Icon(Icons.share_outlined, color: textPrimary),
              title: Text(
                'Поделиться',
                style: GoogleFonts.manrope(color: textPrimary, fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.pop(ctx);
                ShareMomentDialog.show(context, moment);
              },
            ),
            ListTile(
              leading: Icon(Icons.edit_outlined, color: textPrimary),
              title: Text(
                'Редактировать',
                style: GoogleFonts.manrope(color: textPrimary, fontWeight: FontWeight.w700),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _showEditSheet(context, moment);
              },
            ),
            if (isAuthor)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                title: Text(
                  'Удалить момент',
                  style: GoogleFonts.manrope(color: Colors.red, fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmAndDelete(context, moment);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context, MomentModel moment) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Удалить момент?',
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold, color: textPrimary, fontSize: 20),
        ),
        content: Text(
          'Это действие необратимо. Момент будет удалён навсегда.',
          style: GoogleFonts.dmSans(color: textSecondary, fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: GoogleFonts.dmSans(color: textSecondary, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Удалить', style: GoogleFonts.dmSans(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(momentsProvider.notifier).removeMoment(moment.id);
      if (!context.mounted) return;

      setState(() {
        _moments.removeWhere((m) => m.id == moment.id);
        _commentsMap.remove(moment.id);
        _lovedMap.remove(moment.id);
      });

      if (_moments.isEmpty) {
        Navigator.pop(context);
        return;
      }

      final newIndex = _currentIndex >= _moments.length ? _moments.length - 1 : _currentIndex;
      setState(() => _currentIndex = newIndex);
      _pageController.jumpToPage(newIndex);

      AppToast.show(context, 'Момент удалён');
    } catch (e) {
      if (!context.mounted) return;
      AppToast.show(context, 'Не удалось удалить момент: $e', isError: true);
    }
  }

  void _showEditSheet(BuildContext context, MomentModel moment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditMomentSheet(
        moment: moment,
        ref: ref,
        onSaved: (updated) {
          setState(() {
            final idx = _moments.indexWhere((m) => m.id == moment.id);
            if (idx != -1) {
              _moments[idx] = updated;
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    final totalCount = _moments.length;

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: totalCount > 1
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Момент',
                    style: GoogleFonts.manrope(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_currentIndex + 1} / $totalCount',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                ],
              )
            : Text(
                'Момент',
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(Icons.more_vert_rounded, color: textSecondary, size: 24),
            onPressed: () => _showOptionsSheet(
              context,
              _moments[_currentIndex],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Segmented Story Progress Indicator (matches Screenshot 1) ──
          if (totalCount > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: List.generate(totalCount, (i) {
                  final active = i == _currentIndex;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: EdgeInsets.only(right: i == totalCount - 1 ? 0 : 4),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFF35C38) : const Color(0xFFE5E0DA),
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  );
                }),
              ),
            ),

          // ── PageView ───────────────────────────────────────
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: totalCount,
              onPageChanged: (i) {
                setState(() => _currentIndex = i);
                _loadComments(_moments[i].id);
              },
              itemBuilder: (_, i) => _MomentPage(
                key: ValueKey(_moments[i].id),
                moment: _moments[i],
                authState: authState,
                comments: _commentsMap[_moments[i].id] ?? [],
                loved: _lovedMap[_moments[i].id] ?? false,
                onAddComment: (text) =>
                    _addComment(_moments[i], text, authState),
                onToggleLove: () =>
                    _toggleLove(_moments[i], authState),
                onShowOptions: () =>
                    _showOptionsSheet(context, _moments[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Single moment page — the scrollable content + bottom bar
// ─────────────────────────────────────────────────────────────
class _MomentPage extends StatefulWidget {
  const _MomentPage({
    super.key,
    required this.moment,
    required this.authState,
    required this.comments,
    required this.loved,
    required this.onAddComment,
    required this.onToggleLove,
    required this.onShowOptions,
  });

  final MomentModel moment;
  final AuthState authState;
  final List<CommentItemData> comments;
  final bool loved;
  final void Function(String text) onAddComment;
  final VoidCallback onToggleLove;
  final VoidCallback onShowOptions;

  @override
  State<_MomentPage> createState() => _MomentPageState();
}

class _MomentPageState extends State<_MomentPage> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final quoteBg = isDark ? const Color(0xFF2C1B20) : const Color(0xFFFAF0EB);
    final borderInput = isDark ? AppColors.darkBorder : const Color(0xFFE5E0DA);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    final myName = widget.authState.user?.name ?? 'You';
    final partnerName = widget.authState.partner?.name ?? 'Emma';
    final isMilestone = widget.moment.photoUrl == 'milestone';

    final parts = widget.moment.description.split('\n');
    final title = parts.isNotEmpty ? parts[0] : 'Момент';
    final description = parts.length > 1 ? parts.sublist(1).join('\n') : '';
    final dateStr = DateFormat('d MMMM yyyy', 'ru').format(widget.moment.createdAt);

    return Column(
      children: [
        // ── Scrollable content ─────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Photo / Milestone (Aspect Ratio 1:1 matches Screenshot 1)
                if (isMilestone)
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: quoteBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF8B0E2E)
                            : const Color(0xFFFFD1DC),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.favorite_rounded,
                      color: Theme.of(context).primaryColor,
                      size: 64,
                    ),
                  )
                else
                  _PhotoCarousel(
                    photos: widget.moment.photos,
                    isDark: isDark,
                  ),
                const SizedBox(height: 20),

                // 2. Title & metadata
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.favorite_rounded, color: Color(0xFFF35C38), size: 14),
                    const SizedBox(width: 6),
                    Text(
                      '$dateStr${widget.moment.locationName != null && widget.moment.locationName!.isNotEmpty ? " · ${widget.moment.locationName}" : ""}',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Authors
                Row(
                  children: [
                    SizedBox(
                      width: 76,
                      height: 44,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            child: AppAvatar(
                              radius: 20,
                              url: widget.authState.user?.avatarUrl,
                              fallbackLetter: myName,
                            ),
                          ),
                          Positioned(
                            left: 24,
                            child: AppAvatar(
                              radius: 20,
                              url: widget.authState.partner?.avatarUrl,
                              fallbackLetter: partnerName,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$myName & $partnerName',
                            style: GoogleFonts.manrope(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            'Поделились этим моментом',
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 4. Quote / Description
                if (description.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: quoteBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '"$description"',
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : const Color(0xFF8B0E2E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // 5. Comments label
                Text(
                  'КОММЕНТАРИИ',
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: const Color(0xFFB0AAA0),
                  ),
                ),
                const SizedBox(height: 12),

                // 6. Comments list (Matches Screenshot 1 Empty State)
                if (widget.comments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: const Color(0xFFB0AAA0).withValues(alpha: 0.5),
                          size: 32,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Комментариев пока нет.',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFFB0AAA0),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Напишите первый!',
                          style: GoogleFonts.manrope(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFB0AAA0),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ...widget.comments.map((comment) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderInput, width: 0.5),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppAvatar(
                              radius: 16,
                              url: comment.avatarUrl,
                              fallbackLetter: comment.authorName,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        comment.authorName,
                                        style: GoogleFonts.manrope(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: textPrimary,
                                        ),
                                      ),
                                      Text(
                                        comment.timeAgo,
                                        style: GoogleFonts.manrope(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    comment.text,
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),

        // ── Bottom Input Bar (Matches Screenshot 1) ──────────
        Container(
          color: scaffoldBg,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: TextField(
                    controller: _commentController,
                    style: GoogleFonts.manrope(
                      color: textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      filled: false,
                      fillColor: Colors.transparent,
                      hintText: 'Написать ответ...',
                      hintStyle: GoogleFonts.manrope(
                        color: textSecondary.withValues(alpha: 0.5),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: () {
                  widget.onAddComment(_commentController.text.trim());
                  _commentController.clear();
                },
                child: Text(
                  'Отправить',
                  style: GoogleFonts.manrope(
                    color: const Color(0xFFF35C38),
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

}

// ─────────────────────────────────────────────────────────────
// _PhotoCarousel — horizontal PageView over one moment's own photos.
// Bounded to the photo's container (not the full page), so it only
// competes for horizontal drags starting on the photo itself; the outer
// moment-to-moment PageView (also horizontal) handles everything else,
// including once this carousel is scrolled to its first/last photo.
//
// The container is sized to the *cover* photo's real aspect ratio (falling
// back to a portrait default for legacy photos with no recorded
// dimensions) so it doesn't jump around as you swipe between photos of
// different shapes. Each individual photo renders with BoxFit.contain, so
// nothing is ever cropped -- a photo whose own ratio differs from the
// container just gets letterboxed instead of losing content.
// ─────────────────────────────────────────────────────────────
class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel({required this.photos, required this.isDark});

  final List<MomentPhoto> photos;
  final bool isDark;

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  final PageController _pageController = PageController();
  int _activeIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullscreen(String photoUrl) {
    final isLocalFile = photoUrl.isNotEmpty && !photoUrl.startsWith('http');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullscreenImageScreen(
          photoUrl: photoUrl,
          isLocalFile: isLocalFile,
        ),
      ),
    );
  }

  Widget _buildPhoto(String url) {
    final isLocalFile = url.isNotEmpty && !url.startsWith('http');
    return isLocalFile
        ? Image.file(
            File(url),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _brokenImage(),
          )
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (context, url) => Container(
              color: widget.isDark ? AppColors.darkSurface : AppColors.neutral100,
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            errorWidget: (_, __, ___) => _brokenImage(),
          );
  }

  Widget _brokenImage() => Container(
        color: widget.isDark ? AppColors.darkSurface : AppColors.neutral100,
        child: const Icon(Icons.broken_image, size: 48),
      );

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final containerAspectRatio = photos.isNotEmpty ? (photos.first.aspectRatio ?? (4 / 5)) : (4 / 5);
    final letterboxColor = widget.isDark ? AppColors.darkBackground : AppColors.neutral100;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: containerAspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: letterboxColor),
              PageView.builder(
                controller: _pageController,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _activeIndex = i),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => _openFullscreen(photos[i].url),
                  child: _buildPhoto(photos[i].url),
                ),
              ),
              if (photos.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length,
                      (i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _activeIndex ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _activeIndex ? Colors.white : Colors.white.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class FullscreenImageScreen extends StatelessWidget {
  final String photoUrl;
  final bool isLocalFile;

  const FullscreenImageScreen({
    super.key,
    required this.photoUrl,
    required this.isLocalFile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Pinch-to-zoom and pan support
          Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: isLocalFile
                  ? Image.file(
                      File(photoUrl),
                      fit: BoxFit.contain,
                    )
                  : Image.network(
                      photoUrl,
                      fit: BoxFit.contain,
                    ),
            ),
          ),
          // Close button overlay
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.4),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// _EditMomentSheet — bottom sheet for editing moment details
// ─────────────────────────────────────────────────────────────
class _EditMomentSheet extends StatefulWidget {
  final MomentModel moment;
  final WidgetRef ref;
  final Function(MomentModel) onSaved;

  const _EditMomentSheet({
    required this.moment,
    required this.ref,
    required this.onSaved,
  });

  @override
  State<_EditMomentSheet> createState() => _EditMomentSheetState();
}

class _EditMomentSheetState extends State<_EditMomentSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _locController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final parts = widget.moment.description.split('\n');
    final initialTitle = parts.isNotEmpty ? parts[0] : '';
    final initialDesc = parts.length > 1 ? parts.sublist(1).join('\n') : '';

    _titleController = TextEditingController(text: initialTitle);
    _descController = TextEditingController(text: initialDesc);
    _locController = TextEditingController(text: widget.moment.locationName ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _locController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    final loc = _locController.text.trim();

    if (title.isEmpty) {
      AppToast.show(context, 'Укажите название момента ✍️', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final combinedDescription = desc.isEmpty ? title : '$title\n$desc';
      final updated = await widget.ref.read(momentsProvider.notifier).updateMoment(
        momentId: widget.moment.id,
        description: combinedDescription,
        locationName: loc.isEmpty ? null : loc,
      );

      widget.onSaved(updated);
      if (mounted) {
        Navigator.pop(context);
        AppToast.show(context, 'Изменения сохранены! ✨');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppToast.show(context, 'Не удалось сохранить: $e', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderInput = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Редактировать момент',
              style: GoogleFonts.manrope(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // Title input
            Text(
              'НАЗВАНИЕ',
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFB0AAA0),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderInput, width: 0.5),
              ),
              child: TextField(
                controller: _titleController,
                style: GoogleFonts.manrope(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Введите название...',
                  hintStyle: GoogleFonts.manrope(
                    color: textSecondary.withValues(alpha: 0.5),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  prefixIcon: const Icon(Icons.title_rounded, color: Color(0xFFF35C38), size: 20),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(height: 20),

            // Description input
            Text(
              'ОПИСАНИЕ',
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFB0AAA0),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderInput, width: 0.5),
              ),
              child: TextField(
                controller: _descController,
                style: GoogleFonts.manrope(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Добавьте описание или цитату...',
                  hintStyle: GoogleFonts.manrope(
                    color: textSecondary.withValues(alpha: 0.5),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.all(16),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(height: 20),

            // Location input
            Text(
              'МЕСТОПОЛОЖЕНИЕ',
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFB0AAA0),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderInput, width: 0.5),
              ),
              child: TextField(
                controller: _locController,
                style: GoogleFonts.manrope(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Например, Париж, Франция',
                  hintStyle: GoogleFonts.manrope(
                    color: textSecondary.withValues(alpha: 0.5),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  prefixIcon: const Icon(Icons.location_on_rounded, color: Color(0xFFF35C38), size: 20),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(height: 24),

            // Action Button
            ElevatedButton(
              onPressed: _isSaving ? () {} : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF35C38),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      'Сохранить изменения',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
