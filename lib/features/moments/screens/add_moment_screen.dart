import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/design_system.dart';
import '../../../core/providers/moments_provider.dart';
import '../../../core/providers/auth_provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

class AddMomentScreen extends ConsumerStatefulWidget {
  final VoidCallback? onSuccess;

  const AddMomentScreen({super.key, this.onSuccess});

  @override
  ConsumerState<AddMomentScreen> createState() => _AddMomentScreenState();
}

class _AddMomentScreenState extends ConsumerState<AddMomentScreen>
    with SingleTickerProviderStateMixin {
  final _descriptionController = TextEditingController();
  final _locationController    = TextEditingController();
  final _imagePicker           = ImagePicker();

  bool _isEditingLocation = false;
  final _locationFocusNode = FocusNode();

  final List<File> _selectedImages = [];
  DateTime _selectedDate = DateTime.now();
  bool     _isSaving     = false;
  bool     _notifyPartner = true;

  late AnimationController _publishAnim;
  late Animation<double>   _publishScale;

  @override
  void initState() {
    super.initState();
    _publishAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _publishScale = Tween<double>(begin: 1.0, end: 0.96)
        .chain(CurveTween(curve: Curves.easeIn))
        .animate(_publishAnim);

    _descriptionController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    _locationFocusNode.dispose();
    _publishAnim.dispose();
    super.dispose();
  }

  // ─── Pick date ──────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFFF35C38),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  // ─── Show Photo Picker Bottom Sheet ──────────────────────────
  Future<void> _showPhotoPicker() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PhotoSourceSheet(
        isDark: isDark,
        onPickFromGallery: () async {
          Navigator.of(ctx).pop();
          await _pickMultiImages();
        },
        onPickFromCamera: () async {
          Navigator.of(ctx).pop();
          await _pickImage(ImageSource.camera);
        },
      ),
    );
  }

  // Pick single photo from Camera
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (picked != null) {
        setState(() {
          if (_selectedImages.length < 10) {
            _selectedImages.add(File(picked.path));
          } else {
            _showSnack('Максимум 10 фотографий 📸');
          }
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Не удалось открыть камеру 📷');
      }
    }
  }

  // Pick multiple photos from Gallery
  Future<void> _pickMultiImages() async {
    try {
      final List<XFile> picked = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (picked.isNotEmpty) {
        setState(() {
          final spaceLeft = 10 - _selectedImages.length;
          if (spaceLeft <= 0) {
            _showSnack('Максимум 10 фотографий 📸');
            return;
          }
          final filesToAdd = picked
              .take(spaceLeft)
              .map((x) => File(x.path))
              .toList();
          _selectedImages.addAll(filesToAdd);
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Не удалось открыть галерею 📸');
      }
    }
  }

  // ─── Save / Publish ──────────────────────────────────────────
  Future<void> _publish() async {
    if (_selectedImages.isEmpty) return;

    await _publishAnim.forward();
    await _publishAnim.reverse();

    final desc = _descriptionController.text.trim();

    double? lat;
    double? lng;

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      final proceedWithoutGps = await _showGpsWarningDialog(
        'Службы геолокации отключены',
        'Включите геолокацию на устройстве, чтобы прикрепить этот момент к карте. Опубликовать без привязки к карте?',
      );
      if (!proceedWithoutGps) return;
    } else {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        final proceedWithoutGps = await _showGpsWarningDialog(
          'Доступ к геопозиции запрещен',
          'Разрешите доступ к геопозиции в настройках устройства, чтобы этот момент появился на карте. Опубликовать без привязки?',
        );
        if (!proceedWithoutGps) return;
      } else if (permission == LocationPermission.denied) {
        final proceedWithoutGps = await _showGpsWarningDialog(
          'Доступ к геопозиции отклонен',
          'Без доступа к геопозиции момент не появится на карте отношений. Опубликовать без привязки?',
        );
        if (!proceedWithoutGps) return;
      } else {
        setState(() => _isSaving = true);
        try {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
            timeLimit: const Duration(seconds: 8),
          );
          lat = position.latitude;
          lng = position.longitude;
        } catch (_) {
          setState(() => _isSaving = false);
          final proceedWithoutGps = await _showGpsWarningDialog(
            'Ошибка получения координат',
            'Не удалось определить ваше точное местоположение. Опубликовать момент без привязки к карте?',
          );
          if (!proceedWithoutGps) return;
        }
      }
    }

    setState(() => _isSaving = true);

    try {
      await ref.read(momentsProvider.notifier).addMoment(
        photoUrls:    _selectedImages.map((f) => f.path).toList(),
        description:  desc,
        lat:          lat,
        lng:          lng,
        locationName: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _selectedImages.clear();
        _isSaving = false;
        _selectedDate = DateTime.now();
        _descriptionController.clear();
        _locationController.clear();
      });

      _showSnack('Момент сохранён! 💕', isSuccess: true);
      widget.onSuccess?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack('Ошибка сохранения: $e');
    }
  }

  Future<bool> _showGpsWarningDialog(String title, String message) async {
    if (!mounted) return true;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
            color: textPrimary,
            fontSize: 20,
          ),
        ),
        content: Text(
          message,
          style: GoogleFonts.manrope(
            color: textSecondary,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Отмена',
              style: GoogleFonts.manrope(
                color: textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF35C38),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Опубликовать так',
              style: GoogleFonts.manrope(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showSnack(String msg, {bool isSuccess = false}) {
    AppToast.show(context, msg, isError: !isSuccess);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = ref.watch(authProvider);
    const partnerName = 'begussya';

    final bg = isDark ? AppColors.darkBackground : const Color(0xFFF6F3EC);
    final textPri = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final textSec = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);
    final borderCol = isDark ? AppColors.darkBorder : const Color(0xFFE5E0DA);

    final dateLabel = DateFormat('d MMMM, HH:mm', 'ru').format(_selectedDate);
    final isBtnActive = _selectedImages.isNotEmpty;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF7D7A74), size: 24),
          onPressed: () {
            if (widget.onSuccess != null) {
              widget.onSuccess!.call();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          'Новый момент',
          style: GoogleFonts.manrope(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: textPri,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _showSnack('Сохранено в черновики ✍️', isSuccess: true);
            },
            child: Text(
              'Черновик',
              style: GoogleFonts.manrope(
                color: const Color(0xFFF35C38),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _isSaving
            ? _buildSavingState(isDark)
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Photo Grid / Picker Area ────────────────
                          if (_selectedImages.isEmpty)
                            GestureDetector(
                              onTap: _showPhotoPicker,
                              child: Container(
                                height: 180,
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: const Color(0xFFF35C38).withValues(alpha: 0.3),
                                    style: BorderStyle.solid, // solid border or we can paint custom dashed
                                    width: 1.5,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                      ),
                                      child: const Icon(
                                        Icons.image_outlined,
                                        color: Color(0xFFF35C38),
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Добавьте фото момента',
                                      style: GoogleFonts.manrope(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: textPri,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Камера или галерея · до 10 фото',
                                      style: GoogleFonts.manrope(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: textSec,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Horizontal Selected Photos List
                                SizedBox(
                                  height: 110,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _selectedImages.length + 1,
                                    physics: const BouncingScrollPhysics(),
                                    itemBuilder: (ctx, index) {
                                      if (index == _selectedImages.length) {
                                        // The "Add Card" at the end
                                        return GestureDetector(
                                          onTap: _showPhotoPicker,
                                          child: Container(
                                            width: 110,
                                            height: 110,
                                            margin: const EdgeInsets.only(right: 8),
                                            decoration: BoxDecoration(
                                              color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB),
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(
                                                color: const Color(0xFFF35C38).withValues(alpha: 0.3),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: const Center(
                                              child: Icon(
                                                Icons.add,
                                                color: Color(0xFFF35C38),
                                                size: 28,
                                              ),
                                            ),
                                          ),
                                        );
                                      }

                                      final file = _selectedImages[index];
                                      final isCover = index == 0;

                                      return Container(
                                        width: 110,
                                        height: 110,
                                        margin: const EdgeInsets.only(right: 8),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: borderCol, width: 1),
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            // Image view
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(16),
                                              child: Image.file(
                                                file,
                                                fit: BoxFit.cover,
                                                errorBuilder: (ctx, err, stack) {
                                                  try {
                                                    return Image.memory(
                                                      file.readAsBytesSync(),
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (ctx2, err2, stack2) => _buildErrorIcon(),
                                                    );
                                                  } catch (_) {
                                                    return _buildErrorIcon();
                                                  }
                                                },
                                              ),
                                            ),
                                            // Cover badge
                                            if (isCover)
                                              Positioned(
                                                top: 8,
                                                left: 8,
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFF35C38),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    'Обложка',
                                                    style: GoogleFonts.manrope(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            // Delete "X" button
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    _selectedImages.removeAt(index);
                                                  });
                                                },
                                                child: Container(
                                                  width: 22,
                                                  height: 22,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: Colors.black.withValues(alpha: 0.5),
                                                  ),
                                                  child: const Icon(
                                                    Icons.close_rounded,
                                                    color: Colors.white,
                                                    size: 14,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // Help guide
                                Text(
                                  'Перетащите, чтобы изменить порядок · первое фото — обложка',
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: textSec,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 20),

                          // ── Description Header ──────────────────────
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

                          // Description field
                          Container(
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: borderCol, width: 0.5),
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _descriptionController,
                                  maxLines: 4,
                                  maxLength: 300,
                                  style: GoogleFonts.manrope(
                                    color: textPri,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  decoration: InputDecoration(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    hintText: 'Опишите этот момент... (необязательно)',
                                    hintStyle: GoogleFonts.manrope(
                                      color: textSec.withValues(alpha: 0.5),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    counterText: '',
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Counter
                                Align(
                                  alignment: Alignment.bottomRight,
                                  child: Text(
                                    '${_descriptionController.text.length} / 300',
                                    style: GoogleFonts.manrope(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: textSec.withValues(alpha: 0.6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ── Meta Details Card (Date & Location) ─────
                          Container(
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: borderCol, width: 0.5),
                            ),
                            child: Column(
                              children: [
                                // Date Row
                                InkWell(
                                  onTap: _pickDate,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(24),
                                    topRight: Radius.circular(24),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFFFDECE5),
                                          ),
                                          child: const Icon(Icons.calendar_today_rounded, size: 18, color: Color(0xFFF35C38)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'ДАТА И ВРЕМЯ',
                                                style: GoogleFonts.manrope(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: textSec,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                dateLabel,
                                                style: GoogleFonts.manrope(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: textPri,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.chevron_right_rounded, color: textSec.withValues(alpha: 0.6)),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(height: 1, thickness: 1, color: borderCol),
                                // Location Row
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _isEditingLocation = true;
                                    });
                                    _locationFocusNode.requestFocus();
                                  },
                                  borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(24),
                                    bottomRight: Radius.circular(24),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFFFDECE5),
                                          ),
                                          child: const Icon(Icons.location_on_rounded, size: 18, color: Color(0xFFF35C38)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'МЕСТО',
                                                style: GoogleFonts.manrope(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: textSec,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              _isEditingLocation
                                                  ? TextField(
                                                      controller: _locationController,
                                                      focusNode: _locationFocusNode,
                                                      autofocus: true,
                                                      style: GoogleFonts.manrope(
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w800,
                                                        color: textPri,
                                                      ),
                                                      decoration: InputDecoration(
                                                        filled: false,
                                                        fillColor: Colors.transparent,
                                                        hintText: 'Добавить место',
                                                        hintStyle: GoogleFonts.manrope(
                                                          fontSize: 15,
                                                          fontWeight: FontWeight.w800,
                                                          color: textSec,
                                                        ),
                                                        border: InputBorder.none,
                                                        enabledBorder: InputBorder.none,
                                                        focusedBorder: InputBorder.none,
                                                        contentPadding: EdgeInsets.zero,
                                                        isDense: true,
                                                      ),
                                                      onSubmitted: (val) {
                                                        setState(() {
                                                          _isEditingLocation = false;
                                                        });
                                                      },
                                                      onTapOutside: (event) {
                                                        setState(() {
                                                          _isEditingLocation = false;
                                                        });
                                                      },
                                                    )
                                                  : Text(
                                                      _locationController.text.isNotEmpty
                                                          ? _locationController.text
                                                          : 'Добавить место',
                                                      style: GoogleFonts.manrope(
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w800,
                                                        color: _locationController.text.isNotEmpty ? textPri : textSec,
                                                      ),
                                                    ),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.chevron_right_rounded, color: textSec.withValues(alpha: 0.6)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ── Notification Checkbox ───────────────────
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _notifyPartner = !_notifyPartner;
                                  });
                                },
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: _notifyPartner ? const Color(0xFFF35C38) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: _notifyPartner ? const Color(0xFFF35C38) : borderCol,
                                      width: 2,
                                    ),
                                  ),
                                  child: _notifyPartner
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Уведомить $partnerName о новом моменте',
                                  style: GoogleFonts.manrope(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: textPri,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),

                          // ── Publish Bottom CTA Button ───────────────
                          ScaleTransition(
                            scale: _publishScale,
                            child: isBtnActive
                                ? Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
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
                                      onPressed: _publish,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(28),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.favorite, color: Colors.white, size: 20),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Опубликовать момент',
                                            style: GoogleFonts.manrope(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5E0DA),
                                      borderRadius: BorderRadius.circular(28),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'Добавьте фото, чтобы продолжить',
                                      style: GoogleFonts.manrope(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showLocationDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark ? AppColors.darkTextPrimary : const Color(0xFF1D1B20);
    final dialogBg = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final controller = TextEditingController(text: _locationController.text);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: dialogBg,
        title: Text(
          'Указать место',
          style: GoogleFonts.manrope(fontWeight: FontWeight.bold, color: textPri),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Название города или места',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _locationController.text = controller.text.trim();
              });
              Navigator.pop(ctx);
            },
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingState(bool isDark) {
    final primaryColor = Theme.of(context).primaryColor;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.momentCardTint,
              boxShadow: [AppShadows.heart],
            ),
            child: Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Сохраняем воспоминание...',
            style: GoogleFonts.manrope(
              color: isDark ? AppColors.darkTextPrimary : AppColors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '❤️',
            style: TextStyle(fontSize: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorIcon() {
    return const Center(
      child: Icon(
        Icons.broken_image_outlined,
        color: Color(0xFFF35C38),
        size: 28,
      ),
    );
  }
}

// ─── Photo Source Bottom Sheet (Screenshot 3) ─────────────────
class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet({
    required this.isDark,
    required this.onPickFromGallery,
    required this.onPickFromCamera,
  });

  final bool         isDark;
  final VoidCallback onPickFromGallery;
  final VoidCallback onPickFromCamera;

  @override
  Widget build(BuildContext context) {
    final bg      = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    final textPri = isDark ? AppColors.darkTextPrimary     : const Color(0xFF1D1B20);
    final textSec = isDark ? AppColors.darkTextSecondary   : const Color(0xFF7D7A74);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.only(
          topLeft:  Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        24, 12, 24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: textSec.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Добавить фото',
            style: GoogleFonts.manrope(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textPri,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Выберите источник или добавьте до 10 фото сразу',
            style: GoogleFonts.manrope(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: textSec,
            ),
          ),
          const SizedBox(height: 24),

          // Camera option
          _SourceOptionTile(
            icon: Icons.camera_alt_outlined,
            title: 'Снять фото',
            subtitle: 'Открыть камеру',
            onTap: onPickFromCamera,
          ),
          const SizedBox(height: 12),

          // Gallery option
          _SourceOptionTile(
            icon: Icons.photo_library_outlined,
            title: 'Выбрать из галереи',
            subtitle: 'До 10 фото за раз',
            onTap: onPickFromGallery,
          ),
          const SizedBox(height: 20),

          // Cancel
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Отмена',
              style: GoogleFonts.manrope(
                color: textSec,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceOptionTile extends StatelessWidget {
  const _SourceOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData     icon;
  final String       title;
  final String       subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg  = isDark ? const Color(0xFF2C2C3E) : const Color(0xFFFAF0EB);
    final textPri = isDark ? AppColors.darkTextPrimary   : const Color(0xFF1D1B20);
    final textSec = isDark ? AppColors.darkTextSecondary : const Color(0xFF7D7A74);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: Icon(icon, color: const Color(0xFFF35C38), size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.manrope(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textPri,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textSec,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: textSec.withValues(alpha: 0.6),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
