import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/capsules_provider.dart';

class TimeCapsulesScreen extends ConsumerStatefulWidget {
  const TimeCapsulesScreen({super.key});

  @override
  ConsumerState<TimeCapsulesScreen> createState() => _TimeCapsulesScreenState();
}

class _TimeCapsulesScreenState extends ConsumerState<TimeCapsulesScreen> {
  final TextEditingController _messageController = TextEditingController();
  DateTime _openDate = DateTime.now().add(const Duration(days: 365));
  bool _isCreating = false;
  TimeCapsuleModel? _localSelectedCapsule;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _openDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 3650)), // up to 10 years
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: isDark
              ? ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: Color(0xFFF35C38),
                    onPrimary: Colors.white,
                    surface: AppColors.darkSurfaceElevated,
                    onSurface: Colors.white,
                  ),
                )
              : ThemeData.light().copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: Color(0xFFF35C38),
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Color(0xFF1D1B20),
                  ),
                ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _openDate) {
      setState(() {
        _openDate = picked;
      });
    }
  }

  void _sealCapsule() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      AppToast.show(context, 'Пожалуйста, напишите послание! ✍️');
      return;
    }

    try {
      await ref.read(capsulesProvider.notifier).createCapsule(text, _openDate);
      if (!mounted) return;
      AppToast.show(context, 'Капсула запечатана на будущее! 🔒', icon: Icons.lock_outline_rounded);
      
      setState(() {
        _isCreating = false;
        _messageController.clear();
        _openDate = DateTime.now().add(const Duration(days: 365));
        _localSelectedCapsule = null; // Reset to show the latest one
      });
    } catch (e) {
      if (!mounted) return;
      AppToast.show(context, 'Ошибка при запечатывании: $e ⚠️');
    }
  }

  void _showHistorySheet(BuildContext context, List<TimeCapsuleModel> capsules) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final dividerColor = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.only(top: 10, bottom: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              
              Text(
                'История капсул времени',
                style: GoogleFonts.manrope(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Divider(color: dividerColor, height: 1),
              
              if (capsules.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    'У вас пока нет капсул времени.',
                    style: GoogleFonts.manrope(
                      color: textSecondary,
                      fontWeight: FontWeight.w600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: capsules.length,
                    itemBuilder: (context, index) {
                      final capsule = capsules[index];
                      final isOpened = capsule.opensAt.isBefore(DateTime.now());
                      final sealedDate = DateFormat('dd.MM.yyyy').format(capsule.sealedAt);
                      final openDate = DateFormat('dd.MM.yyyy').format(capsule.opensAt);
                      final daysLeft = capsule.opensAt.difference(DateTime.now()).inDays;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFDECE5),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isOpened ? Icons.drafts_rounded : Icons.lock_outline_rounded,
                            color: const Color(0xFFF35C38),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          capsule.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            color: textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Запечатана: $sealedDate · Откроется: $openDate',
                          style: GoogleFonts.manrope(
                            color: textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: isOpened
                            ? Text(
                                'Открыта',
                                style: GoogleFonts.manrope(
                                  color: const Color(0xFF1CB06B),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$daysLeft дн.',
                                    style: GoogleFonts.manrope(
                                      color: const Color(0xFFF35C38),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'до открытия',
                                    style: GoogleFonts.manrope(
                                      color: textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                        onTap: () {
                          setState(() {
                            _localSelectedCapsule = capsule;
                            _isCreating = false;
                          });
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final fieldBg = isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFF1ECE6);

    final authState = ref.watch(authProvider);
    final capsulesState = ref.watch(capsulesProvider);

    // Determine active capsule to show
    TimeCapsuleModel? activeCapsule = _localSelectedCapsule;
    if (activeCapsule == null && capsulesState.capsules.isNotEmpty) {
      activeCapsule = capsulesState.capsules.first;
    }

    final showCreation = _isCreating || capsulesState.capsules.isEmpty;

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
          'Капсула времени',
          style: GoogleFonts.manrope(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        actions: [
          // History Folder icon
          IconButton(
            icon: const Icon(Icons.folder_open_outlined, color: Color(0xFF7D7A74), size: 24),
            onPressed: () => _showHistorySheet(context, capsulesState.capsules),
          ),
          // Heart icon in top right
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(Icons.favorite_rounded, color: const Color(0xFFF35C38), size: 24),
          ),
        ],
      ),
      body: capsulesState.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF35C38)))
          : SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: showCreation
                    ? _buildCreationView(context, textPrimary, textSecondary, cardBg, fieldBg, isDark, borderCol)
                    : _buildDetailView(context, activeCapsule!, textPrimary, textSecondary, authState, cardBg, borderCol, isDark, scaffoldBg),
              ),
            ),
    );
  }

  Widget _buildCreationView(
    BuildContext context,
    Color textPrimary,
    Color textSecondary,
    Color cardBg,
    Color fieldBg,
    bool isDark,
    Color borderCol,
  ) {
    final dateStr = DateFormat('dd MMMM yyyy', 'ru').format(_openDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),

        // Envelope illustration
        Center(
          child: Container(
            width: 180,
            height: 180,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFDECE5),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 100,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Envelope flaps
                  Positioned(
                    top: 0,
                    child: CustomPaint(
                      size: const Size(100, 32),
                      painter: _EnvelopeFlapPainter(),
                    ),
                  ),
                  const Positioned(
                    bottom: 12,
                    child: Icon(Icons.favorite_rounded, color: Color(0xFFF35C38), size: 22),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 32),

        // Headline
        Text(
          'Напишите письмо\nсвоим будущим себе',
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textPrimary,
            height: 1.25,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        // Subtitle
        Text(
          'Запечатайте мысли, фото и сообщения, которые будут закрыты до выбранного дня',
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: textSecondary,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 32),

        // Settings Panel Card
        Container(
          decoration: BoxDecoration(
            color: cardBg,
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
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Open Date Selector Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 18, color: Color(0xFF1D1B20)),
                      const SizedBox(width: 8),
                      Text(
                        'Открыть',
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECE5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Row(
                        children: [
                          Text(
                            dateStr,
                            style: GoogleFonts.manrope(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFF35C38),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFFF35C38), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Divider(color: borderCol, height: 1),
              const SizedBox(height: 16),

              // Message Tinted Box
              Container(
                decoration: BoxDecoration(
                  color: fieldBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _messageController,
                      style: GoogleFonts.manrope(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      maxLines: 5,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: 'Напишите ваше сообщение...',
                        hintStyle: GoogleFonts.manrope(
                          color: textSecondary.withValues(alpha: 0.5),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        filled: false,
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                      onChanged: (text) {
                        setState(() {}); // Re-build to update count
                      },
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Text(
                        '${_messageController.text.length} / 500',
                        style: GoogleFonts.manrope(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: textSecondary.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 48),

        // Action Button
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
            onPressed: _sealCapsule,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(27),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Запечатать капсулу',
                  style: GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 18),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Info label below button
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline_rounded, size: 13, color: textSecondary.withValues(alpha: 0.6)),
            const SizedBox(width: 6),
            Text(
              'После запечатывания открыть будет нельзя до даты',
              style: GoogleFonts.manrope(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: textSecondary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailView(
    BuildContext context,
    TimeCapsuleModel capsule,
    Color textPrimary,
    Color textSecondary,
    AuthState authState,
    Color cardBg,
    Color borderCol,
    bool isDark,
    Color scaffoldBg,
  ) {
    final now = DateTime.now();
    final isOpened = capsule.opensAt.isBefore(now);
    final daysLeft = capsule.opensAt.difference(now).inDays;

    final sealedDateStr = DateFormat('d MMMM yyyy', 'ru').format(capsule.sealedAt);
    final openDateStr = DateFormat('d MMMM yyyy', 'ru').format(capsule.opensAt);

    final myName = authState.user?.name ?? 'Вы';
    final partnerName = authState.partner?.name ?? 'Партнёр';

    // Show Opened view
    if (isOpened) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),

          // Envelope opened illustration
          Center(
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFDECE5),
                border: Border.all(color: const Color(0xFFFDECE5), width: 3),
              ),
              child: const Icon(Icons.drafts_rounded, color: Color(0xFFF35C38), size: 64),
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Ваша капсула времени открыта! ✉️',
            style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Послание из прошлого ($sealedDateStr)',
            style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w500, color: textSecondary),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 32),

          // Sealed Letter content card
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFFFDF9), // parchment-like
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : const Color(0xFFF3EAD8),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                const Icon(Icons.format_quote_rounded, color: Color(0xFFF35C38), size: 36),
                const SizedBox(height: 12),
                Text(
                  capsule.message,
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF4A3E30),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Signatures
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 56,
                      height: 32,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            child: AppAvatar(
                              radius: 14,
                              url: authState.user?.avatarUrl,
                              fallbackLetter: myName,
                            ),
                          ),
                          Positioned(
                            left: 18,
                            child: AppAvatar(
                              radius: 14,
                              url: authState.partner?.avatarUrl,
                              fallbackLetter: partnerName,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Для нас двоих ❤️',
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 48),

          // Create another button
          OutlinedButton(
            onPressed: () {
              setState(() {
                _isCreating = true;
                _localSelectedCapsule = null;
              });
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFF35C38), width: 1.5),
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(27),
              ),
            ),
            child: Text(
              'Создать еще одну капсулу',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFF35C38),
              ),
            ),
          ),
        ],
      );
    }

    // Sealed Countdown UI (Screenshot 1)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),

        // 1. Dark Card with Countdown
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            color: const Color(0xFF221F35),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Large day number
              Text(
                '$daysLeft',
                style: GoogleFonts.manrope(
                  fontSize: 72,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
              ),
              
              Text(
                'дней до открытия',
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),

              const SizedBox(height: 36),

              // Circle with envelope icon & overlay padlock badge
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.mail_outline_rounded, color: Colors.white, size: 28),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFF35C38),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.lock_rounded, color: Colors.white, size: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 2. Sealed Metadata details list in a White Card
        Container(
          decoration: BoxDecoration(
            color: cardBg,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            children: [
              // Sealed on
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.edit_calendar_outlined, color: Color(0xFFF35C38), size: 20),
                    const SizedBox(width: 14),
                    Text(
                      'Запечатана',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      sealedDateStr,
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: borderCol, height: 1),

              // Opens on
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, color: Color(0xFFF35C38), size: 20),
                    const SizedBox(width: 14),
                    Text(
                      'Откроется',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      openDateStr,
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 3. Overlapping Avatars and Both wrote label
        Row(
          children: [
            SizedBox(
              width: 56,
              height: 36,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: scaffoldBg, width: 2),
                      ),
                      child: AppAvatar(
                        radius: 15,
                        url: authState.user?.avatarUrl,
                        fallbackLetter: myName,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: scaffoldBg, width: 2),
                      ),
                      child: AppAvatar(
                        radius: 15,
                        url: authState.partner?.avatarUrl,
                        fallbackLetter: partnerName,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFDECE5),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_outline_rounded,
                    size: 14,
                    color: Color(0xFFF35C38),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    capsule.authorId == authState.user?.id
                        ? '${authState.user?.name ?? "Вы"} написал(а)'
                        : '${authState.partner?.name ?? "Партнёр"} написал(а)',
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFF35C38),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 48),

        // 4. Create another capsule button
        OutlinedButton(
          onPressed: () {
            setState(() {
              _isCreating = true;
              _localSelectedCapsule = null;
            });
          },
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFF35C38), width: 1.5),
            minimumSize: const Size(double.infinity, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(27),
            ),
          ),
          child: Text(
            'Создать еще одну капсулу',
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFF35C38),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Lock notification label at bottom
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFFF35C38)),
            const SizedBox(width: 6),
            Text(
              'Нельзя прочитать до $openDateStr',
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFF35C38),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Envelope flap custom painter for beautiful mockups ──
class _EnvelopeFlapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFDECE5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
