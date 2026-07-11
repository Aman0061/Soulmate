import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/pin_provider.dart';
import '../../auth/screens/pin_setup_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final String title;
  const SettingsScreen({super.key, this.title = 'Настройки'});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // Notification states
  bool _goodMorning = true;
  bool _goodNight = true;
  bool _newMemory = true;
  bool _specialDates = true;
  bool _shareMyArrival = true;

  late final TextEditingController _morningWishController;
  late final TextEditingController _nightWishController;

  @override
  void initState() {
    super.initState();
    _morningWishController = TextEditingController(
      text: 'С добрым утром, любимая! Желаю тебе чудесного и легкого дня. Безумно скучаю и жду нашей встречи! ❤️',
    );
    _nightWishController = TextEditingController(
      text: 'Доброй ночи, любимая! Сладких снов. Пусть тебе приснится что-то прекрасное. Безумно люблю тебя! 🌙❤️',
    );
  }

  @override
  void dispose() {
    _morningWishController.dispose();
    _nightWishController.dispose();
    super.dispose();
  }

  Future<void> _handlePinToggle(BuildContext context, bool enable) async {
    final mode = enable ? PinSetupMode.create : PinSetupMode.confirmToDisable;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PinSetupScreen(mode: mode)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderInput = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    final showNotifications = widget.title == 'Settings' || widget.title == 'Notifications' || widget.title == 'Настройки' || widget.title == 'Уведомления';
    final showAccount = widget.title == 'Settings' || widget.title == 'Настройки';

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── NOTIFICATIONS SECTION ──
              if (showNotifications) ...[
                _buildSectionLabel('УВЕДОМЛЕНИЯ'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      _buildSwitchTile(
                        icon: Icons.videocam_outlined,
                        title: 'Новое воспоминание',
                        subtitle: 'Когда партнёр добавляет момент',
                        value: _newMemory,
                        onChanged: (v) => setState(() => _newMemory = v),
                        iconColor: const Color(0xFFF35C38),
                      ),
                      _buildDivider(borderInput),
                      _buildSwitchTile(
                        icon: Icons.cake_outlined,
                        title: 'Особые даты',
                        subtitle: 'Напоминание за 3 дня',
                        value: _specialDates,
                        onChanged: (v) => setState(() => _specialDates = v),
                        iconColor: const Color(0xFFF35C38),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('УВЕДОМЛЕНИЯ ДЛЯ ПАРТНЁРА'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      _buildSwitchTile(
                        icon: Icons.wb_sunny_rounded,
                        title: 'Доброе утро',
                        subtitle: 'Отправлять пожелание в 08:00',
                        value: _goodMorning,
                        onChanged: (v) => setState(() => _goodMorning = v),
                        iconColor: Colors.orange,
                      ),
                      if (_goodMorning) ...[
                        _buildDivider(borderInput),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: TextField(
                            controller: _morningWishController,
                            maxLines: 3,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Текст пожелания',
                              labelStyle: GoogleFonts.manrope(
                                color: const Color(0xFFF35C38),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                              alignLabelWithHint: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderInput, width: 0.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Color(0xFFF35C38), width: 1.0),
                              ),
                            ),
                          ),
                        ),
                      ],
                      _buildDivider(borderInput),
                      _buildSwitchTile(
                        icon: Icons.nightlight_round_outlined,
                        title: 'Доброй ночи',
                        subtitle: 'Отправлять пожелание в 22:00',
                        value: _goodNight,
                        onChanged: (v) => setState(() => _goodNight = v),
                        iconColor: Colors.indigo,
                      ),
                      if (_goodNight) ...[
                        _buildDivider(borderInput),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          child: TextField(
                            controller: _nightWishController,
                            maxLines: 3,
                            style: GoogleFonts.manrope(
                              fontSize: 14,
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Текст пожелания',
                              labelStyle: GoogleFonts.manrope(
                                color: const Color(0xFFF35C38),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                              alignLabelWithHint: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderInput, width: 0.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Color(0xFFF35C38), width: 1.0),
                              ),
                            ),
                          ),
                        ),
                      ],
                      _buildDivider(borderInput),
                      _buildSwitchTile(
                        icon: Icons.directions_run_rounded,
                        title: 'Статус прибытия',
                        subtitle: 'Сообщать, когда я прибываю домой / на работу',
                        value: _shareMyArrival,
                        onChanged: (v) => setState(() => _shareMyArrival = v),
                        iconColor: const Color(0xFFF35C38),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // ── ACCOUNT SECTION ──
              if (showAccount) ...[
                _buildSectionLabel('АККАУНТ'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.mail_outline_rounded, color: Color(0xFFF35C38), size: 22),
                    title: Text(
                      'Изменить email',
                      style: GoogleFonts.manrope(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0AAA0), size: 20),
                    onTap: () {
                      AppToast.show(context, 'Функция изменения Email в разработке 🚀');
                    },
                  ),
                ),
                const SizedBox(height: 24),
                _buildSectionLabel('БЕЗОПАСНОСТЬ'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderInput, width: 0.5),
                  ),
                  child: _buildSwitchTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'PIN-код',
                    subtitle: 'Запрашивать при запуске приложения',
                    value: ref.watch(pinProvider),
                    onChanged: (v) => _handlePinToggle(context, v),
                    iconColor: const Color(0xFFF35C38),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        label,
        style: GoogleFonts.manrope(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: const Color(0xFFB0AAA0),
        ),
      ),
    );
  }

  Widget _buildDivider(Color color) {
    return Divider(color: color, height: 1, indent: 52);
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Color iconColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textMuted = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          // Icon Container
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.08),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          // Texts
          Expanded(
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
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.manrope(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          // Custom Switch with Checkmark Style
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0xFFF35C38),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Colors.grey.shade300,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              thumbIcon: WidgetStateProperty.resolveWith<Icon?>((Set<WidgetState> states) {
                if (states.contains(WidgetState.selected)) {
                  return const Icon(Icons.check_rounded, color: Color(0xFFF35C38), size: 16);
                }
                return null;
              }),
            ),
          ),
        ],
      ),
    );
  }
}
