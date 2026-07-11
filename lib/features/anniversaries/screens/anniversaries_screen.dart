import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/anniversaries_provider.dart';

class AnniversariesScreen extends ConsumerStatefulWidget {
  const AnniversariesScreen({super.key});

  @override
  ConsumerState<AnniversariesScreen> createState() => _AnniversariesScreenState();
}

class _AnniversariesScreenState extends ConsumerState<AnniversariesScreen> {
  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String selectedEmoji = '🎉';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final emojis = ['🎉', '❤️', '💕', '💎', '🍃', '🏆', '🎁', '🥂', '🏠', '✈️'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheetState) {
          final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
          final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
          final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
          final fieldBg = isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB);

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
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
                  const SizedBox(height: 16),
                  
                  Text(
                    'Новая дата',
                    style: GoogleFonts.manrope(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section Title
                  Text(
                    'ИКОНКА',
                    style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFB0AAA0),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Horizontal Emojis Selector
                  SizedBox(
                    height: 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: emojis.length,
                      itemBuilder: (_, i) {
                        final emoji = emojis[i];
                        final isSelected = selectedEmoji == emoji;
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedEmoji = emoji),
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? Colors.white : const Color(0xFFFDECE5),
                              border: Border.all(
                                color: isSelected ? const Color(0xFFF35C38) : Colors.transparent,
                                width: 1.5,
                              ),
                              boxShadow: isSelected ? [
                                BoxShadow(
                                  color: const Color(0xFFF35C38).withValues(alpha: 0.1),
                                  blurRadius: 8,
                                )
                              ] : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(emoji, style: const TextStyle(fontSize: 20)),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title Text Field
                  Container(
                    decoration: BoxDecoration(
                      color: fieldBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: titleCtrl,
                      autofocus: true,
                      style: GoogleFonts.manrope(
                        color: textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Название (например: Первое свидание)',
                        hintStyle: GoogleFonts.manrope(
                          color: textSecondary.withValues(alpha: 0.5),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date selector trigger button
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xFFF35C38),
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) setSheetState(() => selectedDate = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: fieldBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFFF35C38)),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat('d MMMM yyyy', 'ru').format(selectedDate),
                            style: GoogleFonts.manrope(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right_rounded, color: textSecondary.withValues(alpha: 0.6)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Add button
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(27),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF35C38), Color(0xFFFFAE3E)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFF35C38).withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        ref.read(anniversariesProvider.notifier).add(title, selectedEmoji, selectedDate);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(27),
                        ),
                      ),
                      child: Text(
                        'Добавить дату',
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final anniversaries = ref.watch(anniversariesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final surface = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Годовщины',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        actions: [
          // AppBar Plus icon button
          IconButton(
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF35C38), width: 1.5),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.add, color: Color(0xFFF35C38), size: 18),
            ),
            onPressed: _showAddDialog,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: anniversaries.isEmpty
          ? _buildEmpty(isDark)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              physics: const BouncingScrollPhysics(),
              itemCount: anniversaries.length,
              itemBuilder: (ctx, i) => _buildCard(anniversaries[i], isDark, surface),
            ),
      floatingActionButton: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          gradient: const LinearGradient(
            colors: [Color(0xFFF35C38), Color(0xFFFFAE3E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF35C38).withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _showAddDialog,
          backgroundColor: Colors.transparent,
          elevation: 0,
          hoverElevation: 0,
          focusElevation: 0,
          highlightElevation: 0,
          disabledElevation: 0,
          icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
          label: Text(
            'Добавить',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(AnniversaryItem item, bool isDark, Color surface) {
    final daysLeft = daysUntilAnniversary(item.date);
    final isToday = daysLeft == 0;
    
    // Anniversary calculations
    final nextYear = DateTime(DateTime.now().year, item.date.month, item.date.day).isBefore(DateTime.now())
        ? DateTime.now().year + 1 - item.date.year
        : DateTime.now().year - item.date.year;
    final yearsCount = nextYear > 0 ? nextYear : null;

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    // Dynamic icon colors based on emoji or title (matches screenshot)
    Color circleBg = const Color(0xFFFDECE5);
    Widget iconWidget = const Icon(Icons.favorite_rounded, color: Color(0xFFF35C38), size: 24);

    if (item.title.contains('поцелуй') || item.emoji == '💕') {
      circleBg = const Color(0xFFE8E7FA);
      iconWidget = const Icon(Icons.favorite_rounded, color: Color(0xFF8F8CF2), size: 24);
    } else if (item.title.contains('отношений') || item.emoji == '🎉' || item.emoji == '⭐') {
      circleBg = const Color(0xFFFFF2D6);
      iconWidget = const Icon(Icons.star_border_rounded, color: Color(0xFFFFAE3E), size: 26);
    }

    // Passed days calculation: if next anniversary is far, it passed recently
    final passedDays = 365 - daysLeft;
    final isPassedRecently = passedDays <= 30;

    final badgeText = isToday
        ? 'сегодня 🎉'
        : isPassedRecently
            ? 'прошла $passedDays дн. назад'
            : 'через $daysLeft ${_daysLabel(daysLeft)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderCol, width: isDark ? 1.0 : 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              // Lead Circle Container
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: circleBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(child: iconWidget),
              ),
              const SizedBox(width: 16),

              // Title and Description Column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title and tag
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: GoogleFonts.manrope(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.isSystem) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDECE5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'основная',
                              style: GoogleFonts.manrope(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFF35C38),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Subtitle (date + years)
                    Text(
                      '${DateFormat('d MMMM', 'ru').format(item.date)} · ${yearsCount != null ? "$yearsCount ${_yearsLabel(yearsCount)}" : "ежегодно"}',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Bottom pill status badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF0EB),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF7D7A74),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Delete action
              if (!item.isSystem) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: textSecondary.withValues(alpha: 0.5),
                    size: 20,
                  ),
                  onPressed: () => ref.read(anniversariesProvider.notifier).remove(item.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(bool isDark) {
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFDECE5),
              ),
              child: const Icon(Icons.card_giftcard_rounded, size: 44, color: Color(0xFFF35C38)),
            ),
            const SizedBox(height: 24),
            Text(
              'Нет особых дат',
              style: GoogleFonts.manrope(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Добавьте важные даты —\nгодовщины, праздники и события',
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _daysLabel(int n) {
    if (n % 100 >= 11 && n % 100 <= 14) return 'дней';
    switch (n % 10) {
      case 1: return 'день';
      case 2:
      case 3:
      case 4: return 'дня';
      default: return 'дней';
    }
  }

  String _yearsLabel(int n) {
    if (n % 100 >= 11 && n % 100 <= 14) return 'лет';
    switch (n % 10) {
      case 1: return 'год';
      case 2:
      case 3:
      case 4: return 'года';
      default: return 'лет';
    }
  }
}
