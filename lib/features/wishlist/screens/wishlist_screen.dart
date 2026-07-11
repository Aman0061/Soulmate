import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/models/wish_item.dart';
import '../../../core/providers/wishlist_provider.dart';

// ─── Screen ───────────────────────────────────────────────────────────────────

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  WishCategory? _selectedCategory; // null = All

  void _showAddCategoryDialog(BuildContext context, WidgetRef ref, Function(WishCategory) onAdded) {
    final nameCtrl = TextEditingController();
    final primaryColor = const Color(0xFFF35C38);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Новая категория',
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: primaryColor,
            ),
          ),
          content: TextField(
            controller: nameCtrl,
            autofocus: true,
            style: GoogleFonts.manrope(color: isDark ? AppColors.darkTextPrimary : null),
            decoration: InputDecoration(
              hintText: 'Название категории...',
              hintStyle: GoogleFonts.manrope(color: isDark ? AppColors.darkTextMuted : Colors.grey.shade400),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: primaryColor),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                'Отмена',
                style: GoogleFonts.manrope(
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkTextSecondary : Colors.grey,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final val = nameCtrl.text.trim();
                if (val.isNotEmpty) {
                  final notifier = ref.read(wishCategoriesProvider.notifier);
                  final list = ref.read(wishCategoriesProvider);
                  final exists = list.any((cat) => cat.label.toLowerCase() == val.toLowerCase());
                  if (!exists) {
                    final newCat = WishCategory(
                      id: val.toLowerCase().replaceAll(' ', '_'),
                      label: val,
                      icon: Icons.star_rounded,
                    );
                    notifier.addCategory(newCat);
                    onAdded(newCat);
                  } else {
                    final existingCat = list.firstWhere((cat) => cat.label.toLowerCase() == val.toLowerCase());
                    onAdded(existingCat);
                  }
                  Navigator.pop(dialogCtx);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                'Добавить',
                style: GoogleFonts.manrope(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    WishCategory? selectedCat;
    final primaryColor = const Color(0xFFF35C38);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final categories = ref.watch(wishCategoriesProvider);
            if (selectedCat == null && categories.isNotEmpty) {
              selectedCat = categories.first;
            }
            return StatefulBuilder(
              builder: (ctx, setSheet) => Padding(
                padding:
                    EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white12 : Colors.black12,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Добавить в список желаний',
                        style: GoogleFonts.manrope(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildTextField(titleCtrl, 'Название желания...'),
                      const SizedBox(height: 12),
                      _buildTextField(locationCtrl, 'Место (необязательно)...'),
                      const SizedBox(height: 16),
                      Text(
                        'Категория',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...categories.map((cat) {
                            final sel = selectedCat == cat;
                            return GestureDetector(
                              onTap: () => setSheet(() => selectedCat = cat),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? primaryColor.withValues(alpha: 0.1)
                                      : (isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF5F5F5)),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: sel
                                        ? primaryColor
                                        : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  cat.label,
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: sel
                                        ? primaryColor
                                        : (isDark ? AppColors.darkTextSecondary : Colors.grey.shade700),
                                  ),
                                ),
                              ),
                            );
                          }),
                          // "Добавить категорию" button chip
                          GestureDetector(
                            onTap: () {
                              _showAddCategoryDialog(context, ref, (newCat) {
                                setSheet(() {
                                  selectedCat = newCat;
                                });
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.4),
                                  width: 1.5,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Добавить категорию',
                                    style: GoogleFonts.manrope(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            final t = titleCtrl.text.trim();
                            if (t.isEmpty) return;
                            ref.read(wishlistProvider.notifier).addWish(WishItem(
                                  id: DateTime.now()
                                      .millisecondsSinceEpoch
                                      .toString(),
                                  title: t,
                                  location: locationCtrl.text.trim(),
                                  category: selectedCat ?? WishCategory.other,
                                  avatarUrl: null,
                                ));
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: Text(
                            'Добавить',
                            style: GoogleFonts.manrope(
                                fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: ctrl,
      style: GoogleFonts.manrope(
        fontSize: 15,
        color: isDark ? AppColors.darkTextPrimary : null,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.manrope(color: isDark ? AppColors.darkTextMuted : Colors.grey.shade400),
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8F9FA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wishes = ref.watch(wishlistProvider);
    final categories = ref.watch(wishCategoriesProvider);
    final filtered = _selectedCategory == null
        ? wishes
        : wishes.where((w) => w.category == _selectedCategory).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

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
        title: Text(
          'Список желаний',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Horizontal Categories Scroll
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _CategoryChip(
                    label: 'Все',
                    selected: _selectedCategory == null,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                  ...categories.map((cat) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _CategoryChip(
                        label: cat.label,
                        selected: _selectedCategory == cat,
                        onTap: () => setState(() => _selectedCategory = cat),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Wish List
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        color: borderCol,
                        height: 1,
                      ),
                      itemBuilder: (ctx, i) => _WishTile(item: filtered[i]),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFFF35C38),
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildEmpty() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_border_rounded,
              size: 56, color: isDark ? AppColors.darkBorder : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'Ваш список желаний пуст',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Нажмите +, чтобы добавить первое желание',
            style: GoogleFonts.manrope(
              fontSize: 14,
              color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Mini Stripes Painter ─────────────────────────────────────────────────────

class _MiniStripesPainter extends CustomPainter {
  final Color stripeColor;
  _MiniStripesPainter({required this.stripeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = stripeColor
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    final double step = 12.0;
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

// ─── Category Chip ────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = const Color(0xFFF35C38);
    final unselectedBg = isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1ECE6);
    final unselectedText = isDark ? AppColors.darkTextPrimary : const Color(0xFF49454F);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? selectedBg : unselectedBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : unselectedText,
          ),
        ),
      ),
    );
  }
}

// ─── Wish Tile Widget ─────────────────────────────────────────────────────────

class _WishTile extends ConsumerWidget {
  final WishItem item;

  const _WishTile({required this.item});

  Widget _buildRawAvatar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (item.avatarUrl != null) {
      if (item.avatarUrl!.isNotEmpty) {
        return Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: ClipOval(
            child: Image.network(
              item.avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _stripedPartnerAvatar(isDark),
            ),
          ),
        );
      }
      return _stripedPartnerAvatar(isDark);
    }

    // "Я" avatar
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? AppColors.darkBorder : const Color(0xFFD4CFC7),
      ),
      alignment: Alignment.center,
      child: Text(
        'я',
        style: GoogleFonts.manrope(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _stripedPartnerAvatar(bool isDark) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? AppColors.darkSurface : const Color(0xFFFAF1EB),
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _MiniStripesPainter(stripeColor: const Color(0xFFF5EFEB)),
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final child = _buildRawAvatar(context);
    if (item.isCompleted) {
      return Opacity(opacity: 0.5, child: child);
    }
    return child;
  }

  Widget _buildCategoryIcon(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (item.isCompleted) {
      return Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.transparent,
        ),
        child: const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF1CB06B),
          size: 26,
        ),
      );
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFFDECE5),
        shape: BoxShape.circle,
      ),
      child: Icon(
        item.category.icon == Icons.star_rounded ? Icons.circle_outlined : item.category.icon,
        color: const Color(0xFFF35C38),
        size: 20,
      ),
    );
  }

  void _showOptionsSheet(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.only(top: 12, left: 20, right: 20, bottom: 28),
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
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              if (item.location.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.location,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(
                  item.isCompleted ? Icons.undo_rounded : Icons.check_circle_outline_rounded,
                  color: const Color(0xFFF35C38),
                  size: 22,
                ),
                title: Text(
                  item.isCompleted ? 'Вернуть в список' : 'Выполнить желание',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: textPrimary,
                  ),
                ),
                onTap: () {
                  ref.read(wishlistProvider.notifier).toggleComplete(item.id);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        item.isCompleted ? 'Желание возвращено в список' : 'Поздравляем! Желание выполнено 🎉',
                        style: GoogleFonts.manrope(),
                      ),
                      backgroundColor: item.isCompleted ? Colors.grey.shade800 : Colors.green,
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.edit_outlined,
                  color: Color(0xFFB0AAA0),
                  size: 22,
                ),
                title: Text(
                  'Редактировать',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditDialog(context, ref);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFE53935),
                  size: 22,
                ),
                title: Text(
                  'Удалить',
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: const Color(0xFFE53935),
                  ),
                ),
                onTap: () {
                  ref.read(wishlistProvider.notifier).removeWish(item.id);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Желание удалено',
                        style: GoogleFonts.manrope(),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    final titleCtrl = TextEditingController(text: item.title);
    final locationCtrl = TextEditingController(text: item.location);
    WishCategory selectedCat = item.category;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final categories = ref.watch(wishCategoriesProvider);
            return StatefulBuilder(
              builder: (ctx, setSheet) => Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white12 : Colors.black12,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Редактировать желание',
                        style: GoogleFonts.manrope(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: titleCtrl,
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          color: isDark ? AppColors.darkTextPrimary : null,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Название желания...',
                          hintStyle: GoogleFonts.manrope(color: isDark ? AppColors.darkTextMuted : Colors.grey.shade400),
                          filled: true,
                          fillColor: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: locationCtrl,
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          color: isDark ? AppColors.darkTextPrimary : null,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Место (необязательно)...',
                          hintStyle: GoogleFonts.manrope(color: isDark ? AppColors.darkTextMuted : Colors.grey.shade400),
                          filled: true,
                          fillColor: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8F9FA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Категория',
                        style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.darkTextSecondary : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...categories.map((cat) {
                            final sel = selectedCat == cat;
                            return GestureDetector(
                              onTap: () => setSheet(() => selectedCat = cat),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? const Color(0xFFF35C38).withValues(alpha: 0.1)
                                      : (isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF5F5F5)),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: sel ? const Color(0xFFF35C38) : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  cat.label,
                                  style: GoogleFonts.manrope(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: sel ? const Color(0xFFF35C38) : (isDark ? AppColors.darkTextSecondary : Colors.grey.shade700),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            final t = titleCtrl.text.trim();
                            if (t.isEmpty) return;
                            ref.read(wishlistProvider.notifier).editWish(
                                  item.id,
                                  t,
                                  locationCtrl.text.trim(),
                                  selectedCat,
                                );
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Изменения сохранены',
                                  style: GoogleFonts.manrope(),
                                ),
                                backgroundColor: const Color(0xFFF35C38),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF35C38),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: Text(
                            'Сохранить',
                            style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => _showOptionsSheet(context, ref),
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            // Category icon / checkmark
            _buildCategoryIcon(context),
            const SizedBox(width: 14),

            // Title + location
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: item.isCompleted
                          ? (isDark ? AppColors.darkTextMuted : const Color(0xFFB0AAA0))
                          : (isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20)),
                      decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (item.location.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.location,
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: item.isCompleted
                            ? (isDark ? Colors.white10 : const Color(0xFFD8D0DC))
                            : (isDark ? AppColors.darkTextSecondary : const Color(0xFFB0AAA0)),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Avatar + Heart
            Row(
              children: [
                _buildAvatar(context),
                const SizedBox(width: 12),
                Opacity(
                  opacity: item.isCompleted ? 0.4 : 1.0,
                  child: GestureDetector(
                    onTap: () => ref.read(wishlistProvider.notifier).toggleLike(item.id),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        item.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        key: ValueKey(item.isLiked),
                        color: item.isLiked
                            ? (item.isCompleted ? const Color(0xFFF9CFC7) : const Color(0xFFF35C38))
                            : const Color(0xFFB0AAA0),
                        size: 24,
                      ),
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
