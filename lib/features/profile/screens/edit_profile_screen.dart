import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/supabase_service.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _avatarController;
  late CoupleMilestone _selectedMilestone;
  late DateTime _selectedStartDate;
  bool _isSaving = false;
  File? _selectedLocalImage;

  @override
  void initState() {
    super.initState();
    final authState = ref.read(authProvider);
    _nameController = TextEditingController(text: authState.user?.name ?? '');
    _avatarController = TextEditingController(text: authState.user?.avatarUrl ?? '');
    _selectedMilestone = authState.couple?.milestone ?? CoupleMilestone.dating;
    _selectedStartDate = authState.couple?.startedAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: Theme.of(ctx).primaryColor,
            onPrimary: Colors.white,
            surface: Theme.of(ctx).brightness == Brightness.dark
                ? AppColors.darkSurfaceElevated
                : AppColors.surfaceContainerLowest,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedStartDate = picked);
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim();
      String avatarUrl = _avatarController.text.trim();

      // If a local image was picked, upload it first
      if (_selectedLocalImage != null) {
        final supabase = ref.read(supabaseServiceProvider);
        avatarUrl = await supabase.uploadAvatar(_selectedLocalImage!);
      }

      // Update user details
      await ref.read(authProvider.notifier).updateProfile(name: name, avatarUrl: avatarUrl);
      
      // Update couple details if a couple is linked
      if (ref.read(authProvider).couple != null) {
        await ref.read(authProvider.notifier).updateMilestone(_selectedMilestone);
        await ref.read(authProvider.notifier).updateCoupleStartDate(_selectedStartDate);
      }

      if (mounted) {
        AppToast.show(context, 'Профиль успешно обновлен! 💕', icon: Icons.check_circle_rounded);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context, 'Ошибка при сохранении: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _showPhotoPicker() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Выберите фото профиля',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: primaryColor),
                title: Text('Выбрать из галереи', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              Divider(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: primaryColor),
                title: Text('Сделать снимок', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 800,
        maxHeight: 800,
      );
      if (picked != null) {
        setState(() => _selectedLocalImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context, 'Не удалось открыть камеру или галерею 📷', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final cardBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final borderInput = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);
    final scaffoldBg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);

    final formattedDate = DateFormat('d MMMM yyyy', 'ru').format(_selectedStartDate);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFF35C38), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Редактировать профиль',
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
        child: _isSaving
            ? Center(
                child: CircularProgressIndicator(color: theme.primaryColor),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Profile Photo Header ──
                      Center(
                        child: GestureDetector(
                          onTap: _showPhotoPicker,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 54,
                                backgroundColor: const Color(0xFFFDECE5),
                                backgroundImage: _selectedLocalImage != null
                                    ? FileImage(_selectedLocalImage!)
                                    : (_avatarController.text.trim().isNotEmpty
                                        ? NetworkImage(_avatarController.text.trim()) as ImageProvider
                                        : null),
                                child: _selectedLocalImage == null && _avatarController.text.trim().isEmpty
                                    ? const Icon(Icons.person_rounded, size: 54, color: Color(0xFFF35C38))
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF35C38),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark ? AppColors.darkSurface : Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ── Name Input ──
                      _buildSectionLabel('ИМЯ ПОЛЬЗОВАТЕЛЯ'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        style: GoogleFonts.manrope(color: textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Пожалуйста, введите имя';
                          }
                          return null;
                        },
                        decoration: _buildInputDecoration(
                          hint: 'Ваше имя',
                          icon: Icons.person_outline_rounded,
                          isDark: isDark,
                          theme: theme,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Couple settings ──
                      if (ref.read(authProvider).couple != null) ...[
                        _buildSectionLabel('ДАННЫЕ ПАРЫ'),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: borderInput, width: 0.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Milestone Dropdown
                              Text(
                                'Статус отношений',
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<CoupleMilestone>(
                                value: _selectedMilestone,
                                dropdownColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                                style: GoogleFonts.manrope(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                                icon: const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFFF35C38)),
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  filled: true,
                                  fillColor: isDark ? AppColors.darkSurface : Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: borderInput, width: 0.5),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(color: borderInput, width: 0.5),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: const BorderSide(color: Color(0xFFF35C38), width: 1.0),
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: CoupleMilestone.dating,
                                    child: Text('Встречаемся 💘'),
                                  ),
                                  DropdownMenuItem(
                                    value: CoupleMilestone.inRelationship,
                                    child: Text('В отношениях 💑'),
                                  ),
                                  DropdownMenuItem(
                                    value: CoupleMilestone.engaged,
                                    child: Text('Помолвлены 💍'),
                                  ),
                                  DropdownMenuItem(
                                    value: CoupleMilestone.married,
                                    child: Text('В браке 💒'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _selectedMilestone = value);
                                  }
                                },
                              ),
                              const SizedBox(height: 16),

                              // Date Start
                              Text(
                                'Дата начала отношений',
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: _pickDate,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.darkSurface : Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: borderInput, width: 0.5),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFFF35C38)),
                                      const SizedBox(width: 12),
                                      Text(
                                        formattedDate,
                                        style: GoogleFonts.manrope(
                                          fontSize: 14,
                                          color: textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),

                      // ── Save Button ──
                      ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF35C38),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                        ),
                        child: Text(
                          'Сохранить',
                          style: GoogleFonts.manrope(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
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

  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
    required ThemeData theme,
  }) {
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFFAF0EB);
    return InputDecoration(
      prefixIcon: Icon(icon, color: const Color(0xFFF35C38), size: 20),
      hintText: hint,
      hintStyle: GoogleFonts.manrope(color: isDark ? AppColors.darkTextSecondary : const Color(0xFFB0AAA0), fontSize: 14, fontWeight: FontWeight.w500),
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: borderCol, width: 0.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: borderCol, width: 0.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: Color(0xFFF35C38), width: 1.0),
      ),
    );
  }
}
