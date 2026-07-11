import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/anniversaries_provider.dart';
import '../../../core/models/models.dart';
import '../../home/screens/app_shell.dart';

class _CustomDateItem {
  final String name;
  final DateTime date;

  _CustomDateItem({required this.name, required this.date});
}

class CoupleSetupFlow extends ConsumerStatefulWidget {
  const CoupleSetupFlow({super.key});

  @override
  ConsumerState<CoupleSetupFlow> createState() => _CoupleSetupFlowState();
}

class _CoupleSetupFlowState extends ConsumerState<CoupleSetupFlow> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 3;

  // Step 1: Dating Start Date
  DateTime _startedAt = DateTime.now().subtract(const Duration(days: 365));

  // Step 2: Milestone
  CoupleMilestone _milestone = CoupleMilestone.inRelationship;

  // Step 3: Special Dates
  DateTime? _firstKiss;
  final List<_CustomDateItem> _customDates = [];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _finishSetup();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _finishSetup() async {
    final authNotifier = ref.read(authProvider.notifier);

    // Save selections
    await authNotifier.updateCoupleStartDate(_startedAt);
    await authNotifier.updateMilestone(_milestone);

    // Persist the special dates collected in step 3 to the anniversaries table.
    final anniversariesNotifier = ref.read(anniversariesProvider.notifier);
    if (_firstKiss != null) {
      await anniversariesNotifier.add('Первый поцелуй', '💋', _firstKiss!);
    }
    for (final custom in _customDates) {
      await anniversariesNotifier.add(custom.name, '✈️', custom.date);
    }

    if (mounted) {
      // Go to main app
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    }
  }

  Future<void> _selectDate(BuildContext context, String title, DateTime initial, Function(DateTime) onSelected) async {
    DateTime tempDate = initial;
    await showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (BuildContext sheetContext) {
        return Container(
          height: 300,
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Отмена', style: TextStyle(color: AppColors.neutral500)),
                  ),
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  TextButton(
                    onPressed: () {
                      onSelected(tempDate);
                      Navigator.of(sheetContext).pop();
                    },
                    child: Text('Готово', style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: Theme.of(context).brightness,
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: initial,
                    maximumDate: DateTime.now(),
                    onDateTimeChanged: (DateTime newDate) {
                      tempDate = newDate;
                    },
                  ),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final bgCard = isDark ? AppColors.darkSurfaceElevated : AppColors.lightSurface;
    final borderInput = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final currentUserAvatar = authState.user?.avatarUrl.isNotEmpty == true 
        ? authState.user!.avatarUrl 
        : 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200';
    final partnerUserAvatar = authState.partner?.avatarUrl.isNotEmpty == true 
        ? authState.partner!.avatarUrl 
        : 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Bar
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 4,
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: MediaQuery.of(context).size.width * ((_currentStep + 1) / _totalSteps),
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.primaryColor,
                    boxShadow: [
                      BoxShadow(
                        color: theme.primaryColor.withValues(alpha: 0.5),
                        blurRadius: 4,
                      )
                    ],
                  ),
                ),
              ],
            ),

            // Top navigation
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: _prevStep,
                  ),
                  Text(
                    'ШАГ ${_currentStep + 1} ИЗ $_totalSteps',
                    style: AppTypography.textTheme(textSecondary).labelLarge?.copyWith(
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(width: 48), // spacer to center text
                ],
              ),
            ),

            // Main View Wizard
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() {
                    _currentStep = index;
                  });
                },
                children: [
                  // Step 1: Connect Success & Start Date
                  _buildStep1(isDark, textPrimary, textSecondary, bgCard, borderInput, currentUserAvatar, partnerUserAvatar),

                  // Step 2: Milestone Selection
                  _buildStep2(isDark, textPrimary, textSecondary, bgCard, borderInput),

                  // Step 3: Special Dates
                  _buildStep3(isDark, textPrimary, textSecondary, bgCard, borderInput),
                ],
              ),
            ),

            // Bottom Navigation Footer
            Container(
              padding: const EdgeInsets.all(AppSpacing.s6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    isDark ? AppColors.darkBackground : AppColors.lightBackground,
                    (isDark ? AppColors.darkBackground : AppColors.lightBackground).withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ElevatedButton(
                  onPressed: _nextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    foregroundColor: AppColors.neutral0,
                    shadowColor: theme.primaryColor.withValues(alpha: 0.35),
                    elevation: 8,
                    shape: const StadiumBorder(),
                    minimumSize: const Size(double.infinity, 56),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentStep == _totalSteps - 1 ? 'ВСЁ ГОТОВО ♥' : 'ДАЛЕЕ',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Step 1: Match Success & Start Date ---
  Widget _buildStep1(
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color bgCard,
    Color borderInput,
    String myAvatar,
    String partnerAvatar,
  ) {
    final formattedDate = DateFormat('d MMMM yyyy', 'ru').format(_startedAt);
    final primaryColor = Theme.of(context).primaryColor;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.s4),
              // Overlapping Avatars
              Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // My Avatar
                      Transform.translate(
                        offset: const Offset(12, 0),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? bgCard : Colors.white,
                              width: 4,
                            ),
                            boxShadow: [AppShadows.sm],
                            image: DecorationImage(
                              image: NetworkImage(myAvatar),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      // Partner Avatar
                      Transform.translate(
                        offset: const Offset(-12, 0),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? bgCard : Colors.white,
                              width: 4,
                            ),
                            boxShadow: [AppShadows.sm],
                            image: DecorationImage(
                              image: NetworkImage(partnerAvatar),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Heart icon badge
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? bgCard : Colors.white,
                      boxShadow: [AppShadows.md],
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryColor.withValues(alpha: 0.1),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.favorite_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s6),

              // Headlines
              Text(
                'Вы соединены! 🎉',
                style: AppTypography.displayHero(textPrimary).copyWith(fontSize: 32),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'Теперь настроим историю вашей любви',
                style: TextStyle(color: textSecondary, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s10),

              // Input Date Button
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'КОГДА ВЫ НАЧАЛИ ВСТРЕЧАТЬСЯ?',
                  style: themeHeadingCaps(textSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              InkWell(
                onTap: () => _selectDate(
                  context,
                  'Начало отношений',
                  _startedAt,
                  (date) => setState(() => _startedAt = date),
                ),
                borderRadius: AppBorderRadius.md,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.neutral50,
                    borderRadius: AppBorderRadius.md,
                    border: Border.all(color: borderInput, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month, color: textSecondary),
                      const SizedBox(width: 12),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_drop_down, color: textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s6),
              
              // Decorative wheel preview helper
              Container(
                padding: const EdgeInsets.all(AppSpacing.s4),
                decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: AppBorderRadius.lg,
                  border: Border.all(color: borderInput, width: 1),
                ),
                child: Column(
                  children: [
                    Text(
                      'Вы встречаетесь уже:',
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${DateTime.now().difference(_startedAt).inDays} дней 💖',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Step 2: Milestone Selection ---
  Widget _buildStep2(
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color bgCard,
    Color borderInput,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.s4),
              Text(
                'На каком вы этапе?',
                style: AppTypography.displayHero(textPrimary).copyWith(fontSize: 32),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'Это поможет нам отмечать ваши праздники.',
                style: TextStyle(color: textSecondary, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s8),

              // Milestone Cards List
              _buildMilestoneCard(
                CoupleMilestone.dating,
                '💫',
                'Просто встречаемся',
                isDark,
                textPrimary,
                borderInput,
              ),
              const SizedBox(height: 12),
              _buildMilestoneCard(
                CoupleMilestone.inRelationship,
                '💑',
                'В отношениях',
                isDark,
                textPrimary,
                borderInput,
              ),
              const SizedBox(height: 12),
              _buildMilestoneCard(
                CoupleMilestone.engaged,
                '💍',
                'Помолвлены',
                isDark,
                textPrimary,
                borderInput,
              ),
              const SizedBox(height: 12),
              _buildMilestoneCard(
                CoupleMilestone.married,
                '💒',
                'В браке',
                isDark,
                textPrimary,
                borderInput,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneCard(
    CoupleMilestone itemMilestone,
    String emoji,
    String title,
    bool isDark,
    Color textPrimary,
    Color borderInput,
  ) {
    final isSelected = _milestone == itemMilestone;
    final primaryColor = Theme.of(context).primaryColor;

    return InkWell(
      onTap: () {
        setState(() {
          _milestone = itemMilestone;
        });
      },
      borderRadius: AppBorderRadius.xl,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.momentCard 
              : (isDark ? AppColors.darkSurface : AppColors.neutral0),
          borderRadius: AppBorderRadius.xl,
          border: Border.all(
            color: isSelected ? primaryColor : borderInput,
            width: 2.0,
          ),
          boxShadow: [AppShadows.sm],
        ),
        child: Row(
          children: [
            // Emoji circle
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected 
                    ? Colors.white 
                    : (isDark ? AppColors.darkSurfaceElevated : AppColors.neutral50),
                boxShadow: isSelected ? [AppShadows.sm] : null,
              ),
              alignment: Alignment.center,
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 22),
              ),
            ),
            const SizedBox(width: 16),
            // Title
            Text(
              title,
              style: TextStyle(
                color: isSelected ? primaryColor : textPrimary,
                fontSize: 18,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: primaryColor,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  // --- Step 3: Special Dates ---
  Widget _buildStep3(
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color bgCard,
    Color borderInput,
  ) {
    final firstDateStr = DateFormat('d MMMM yyyy', 'ru').format(_startedAt);
    final kissDateStr = _firstKiss != null 
        ? DateFormat('d MMMM yyyy', 'ru').format(_firstKiss!)
        : 'Добавить дату';
    final primaryColor = Theme.of(context).primaryColor;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.s4),
              Text(
                'Особые даты',
                style: AppTypography.displayHero(textPrimary).copyWith(fontSize: 32),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                'Важные события, о которых мы напомним вам заранее.',
                style: TextStyle(color: textSecondary, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.s8),

              // Date 1: First Date
              _buildSpecialDateRow(
                '💝 Первая дата',
                firstDateStr,
                () => _selectDate(
                  context,
                  'Первая дата',
                  _startedAt,
                  (date) => setState(() => _startedAt = date),
                ),
                textPrimary,
                textSecondary,
                borderInput,
                isDark,
              ),
              const SizedBox(height: 16),

              // Date 2: First Kiss
              _buildSpecialDateRow(
                '💋 Первый поцелуй',
                kissDateStr,
                () => _selectDate(
                  context,
                  'Первый поцелуй',
                  _firstKiss ?? DateTime.now(),
                  (date) => setState(() => _firstKiss = date),
                ),
                textPrimary,
                _firstKiss != null ? textPrimary : textSecondary,
                borderInput,
                isDark,
              ),
              const SizedBox(height: 16),

              // Custom Dates list
              ...List.generate(_customDates.length, (index) {
                final item = _customDates[index];
                final dateStr = DateFormat('d MMMM yyyy', 'ru').format(item.date);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildSpecialDateRow(
                    '✈️ ${item.name}',
                    dateStr,
                    () {
                      _showCustomNameDialog(context, borderInput, isDark, textPrimary, editIndex: index);
                    },
                    textPrimary,
                    textPrimary,
                    borderInput,
                    isDark,
                  ),
                );
              }),

              // Add date button helper
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    _showCustomNameDialog(context, borderInput, isDark, textPrimary);
                  },
                  icon: Icon(Icons.add, color: primaryColor, size: 16),
                  label: Text(
                    'Добавить дату',
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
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

  Widget _buildSpecialDateRow(
    String title,
    String value,
    VoidCallback onTap,
    Color textPrimary,
    Color textValueColor,
    Color borderInput,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: AppBorderRadius.md,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.neutral50,
              borderRadius: AppBorderRadius.md,
              border: Border.all(color: borderInput, width: 1.5),
            ),
            child: Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: textValueColor,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Icon(Icons.calendar_month, color: textValueColor.withValues(alpha: 0.6)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCustomNameDialog(
    BuildContext context,
    Color borderInput,
    bool isDark,
    Color textPrimary, {
    int? editIndex,
  }) {
    final nameController = TextEditingController(
      text: editIndex != null ? _customDates[editIndex].name : '',
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: AppBorderRadius.xxl),
          elevation: 12,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    editIndex != null ? 'Редактировать событие' : 'Свое событие',
                    style: TextStyle(
                      fontFamily: 'Playfair Display',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Название события',
                    style: TextStyle(
                      fontFamily: 'DM Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                      fontFamily: 'DM Sans',
                    ),
                    decoration: InputDecoration(
                      hintText: 'Например: Первое путешествие',
                      hintStyle: TextStyle(
                        color: (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary).withValues(alpha: 0.5),
                        fontSize: 15,
                      ),
                      filled: true,
                      fillColor: isDark ? AppColors.darkSurface : AppColors.neutral50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: AppBorderRadius.md,
                        borderSide: BorderSide(color: borderInput, width: 1.5),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppBorderRadius.md,
                        borderSide: BorderSide(color: borderInput, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppBorderRadius.md,
                        borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (editIndex != null) ...[
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _customDates.removeAt(editIndex);
                            });
                            Navigator.of(dialogContext).pop();
                          },
                          icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                          label: const Text(
                            'Удалить',
                            style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'DM Sans',
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                      TextButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                        child: Text(
                          'Отмена',
                          style: TextStyle(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'DM Sans',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          final eventName = nameController.text.trim();
                          if (eventName.isEmpty) return;

                          Navigator.of(dialogContext).pop();
                          
                          _selectDate(
                            context,
                            eventName,
                            editIndex != null ? _customDates[editIndex].date : DateTime.now(),
                            (date) {
                              setState(() {
                                if (editIndex != null) {
                                  _customDates[editIndex] = _CustomDateItem(name: eventName, date: date);
                                } else {
                                  _customDates.add(_CustomDateItem(name: eventName, date: date));
                                }
                              });
                            },
                          );
                        },
                        child: Text(
                          'Далее',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'DM Sans',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  TextStyle themeHeadingCaps(Color color) {
    return TextStyle(
      fontFamily: 'DM Sans',
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.0,
      color: color,
    );
  }
}
