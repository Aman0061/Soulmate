import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/auth_provider.dart';

class ShareMomentDialog extends ConsumerWidget {
  final MomentModel moment;

  const ShareMomentDialog({
    super.key,
    required this.moment,
  });

  static void show(BuildContext context, MomentModel moment) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.6),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return ShareMomentDialog(moment: moment);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final curve = CurvedAnimation(parent: anim1, curve: Curves.easeOutBack);
        return ScaleTransition(
          scale: curve,
          child: FadeTransition(
            opacity: anim1,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final myName = authState.user?.name ?? 'You';
    final partnerName = authState.partner?.name ?? 'Partner';
    
    // Parse title & description
    final parts = moment.description.split('\n');
    final title = parts.isNotEmpty ? parts[0] : 'Moment';
    final dateStr = DateFormat('dd MMMM yyyy', 'ru').format(moment.createdAt);
    final locationStr = moment.locationName ?? 'Malibu, CA';

    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF82704E), // Dark bronze-gold
              Color(0xFFBCA374), // Light bronze-gold
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Bar with Close X
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withValues(alpha: 0.15),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'ПОДЕЛИТЬСЯ МОМЕНТОМ',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(width: 36), // Spacer to balance back button
                            ],
                          ),
                        ),

                        const Spacer(),

                        // White Card
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 30,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Moment Image
                                Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: AspectRatio(
                                      aspectRatio: 1.25,
                                      child: moment.photoUrl == 'milestone'
                                          ? Container(
                                              color: const Color(0xFFFFF5F7),
                                              alignment: Alignment.center,
                                              child: Icon(
                                                Icons.favorite_rounded,
                                                color: Theme.of(context).primaryColor,
                                                size: 72,
                                              ),
                                            )
                                          : CachedNetworkImage(
                                              imageUrl: moment.photoUrl,
                                              fit: BoxFit.cover,
                                              errorWidget: (_, __, ___) => Container(
                                                color: Colors.grey.shade200,
                                                child: const Icon(Icons.photo, size: 48),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),

                                // Overlapping Avatars (positioned slightly over image bottom)
                                Transform.translate(
                                  offset: const Offset(0, -22),
                                  child: SizedBox(
                                    width: 68,
                                    height: 36,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Positioned(
                                          left: 0,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2.5),
                                            ),
                                            child: AppAvatar(
                                              radius: 16,
                                              url: authState.user?.avatarUrl,
                                              fallbackLetter: myName,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: 20,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2.5),
                                            ),
                                            child: AppAvatar(
                                              radius: 16,
                                              url: authState.partner?.avatarUrl,
                                              fallbackLetter: partnerName,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Card Text Details
                                Padding(
                                  padding: const EdgeInsets.only(left: 20, right: 20, bottom: 28),
                                  child: Column(
                                    children: [
                                      Text(
                                        title,
                                        style: GoogleFonts.playfairDisplay(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.neutral800,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 8),
                                      Column(
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.favorite_rounded, color: Theme.of(context).primaryColor, size: 14),
                                              const SizedBox(width: 6),
                                              Text(
                                                dateStr,
                                                style: GoogleFonts.dmSans(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.neutral500,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            locationStr,
                                            style: GoogleFonts.dmSans(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.neutral500,
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 32),
                                      Text(
                                        'Soulmate',
                                        style: GoogleFonts.playfairDisplay(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).primaryColor,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Share Actions Row
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _ShareActionItem(
                                icon: Icons.motion_photos_on_outlined,
                                label: 'ИСТОРИИ',
                                onTap: () {
                                  AppToast.show(context, 'Делимся в Instagram Stories... 📸');
                                },
                              ),
                              _ShareActionItem(
                                icon: Icons.chat_bubble_outline_rounded,
                                label: 'WHATSAPP',
                                onTap: () {
                                  AppToast.show(context, 'Открываем WhatsApp... 💬');
                                },
                              ),
                              _ShareActionItem(
                                icon: Icons.switch_account_outlined,
                                label: 'FACEBOOK',
                                onTap: () {
                                  AppToast.show(context, 'Открываем Facebook... 👥');
                                },
                              ),
                              _ShareActionItem(
                                icon: Icons.download_rounded,
                                label: 'СОХРАНИТЬ',
                                onTap: () {
                                  AppToast.show(context, 'Сохранено в галерею! 📥');
                                },
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Cancel button at bottom
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Text(
                            'Отмена',
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ShareActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShareActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
              color: Colors.white.withValues(alpha: 0.1),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.white.withValues(alpha: 0.85),
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
