import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../models/leave_application.dart';
import '../../utils/constants/colors.dart';

class LeaveTypeOption {
  const LeaveTypeOption({
    required this.code,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String code;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
}

const leaveTypeOptions = [
  LeaveTypeOption(
    code: 'CL',
    label: 'Casual Leave (CL)',
    subtitle: 'For personal work',
    icon: Icons.beach_access_rounded,
    color: Color(0xFF1B823E),
  ),
  LeaveTypeOption(
    code: 'SL',
    label: 'Short Leave (SL)',
    subtitle: 'For short duration',
    icon: Icons.calendar_month_rounded,
    color: Color(0xFF2E7DD2),
  ),
  LeaveTypeOption(
    code: 'Sick',
    label: 'Sick Leave (Sick)',
    subtitle: 'Due to illness',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFD64545),
  ),
  LeaveTypeOption(
    code: 'SIL',
    label: 'Special / SIL (SIL)',
    subtitle: 'For special cases',
    icon: Icons.star_rounded,
    color: Color(0xFF7E57C2),
  ),
];

Future<LeaveApplication?> showApplyLeaveSheet(BuildContext context) {
  return showModalBottomSheet<LeaveApplication>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) => const ApplyLeaveSheet(),
  );
}

class ApplyLeaveSheet extends StatefulWidget {
  const ApplyLeaveSheet({super.key});

  @override
  State<ApplyLeaveSheet> createState() => _ApplyLeaveSheetState();
}

class _ApplyLeaveSheetState extends State<ApplyLeaveSheet> {
  static final _dateFormat = DateFormat('d MMM yyyy');

  String _typeCode = 'CL';
  late DateTime _from;
  late DateTime _to;
  final _reason = TextEditingController();
  String? _attachmentName;
  String? _attachmentPath;
  Uint8List? _attachmentBytes;
  String? _reasonError;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _from = DateTime(today.year, today.month, today.day);
    _to = _from;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  LeaveTypeOption get _selectedType =>
      leaveTypeOptions.firstWhere((item) => item.code == _typeCode);

  Color get _softPrimary => AppColors.primary.withValues(alpha: 0.12);

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom ? _from : _to;
    final firstDate = isFrom ? DateTime(2020) : _from;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate) ? firstDate : initial,
      firstDate: firstDate,
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _from = picked;
        if (_to.isBefore(_from)) _to = _from;
      } else {
        _to = picked;
      }
    });
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _reasonError = 'Please enter a reason for leave.');
      return;
    }
    Navigator.pop(
      context,
      LeaveApplication(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        typeCode: _selectedType.code,
        typeLabel: _selectedType.label,
        from: _from,
        to: _to,
        reason: reason,
        attachmentName: _attachmentName,
        attachmentPath: _attachmentPath,
        attachmentBytes: _attachmentBytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9D9D9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(),
                      const SizedBox(height: 22),
                      _leaveTypeSection(),
                      const SizedBox(height: 20),
                      _datesSection(),
                      const SizedBox(height: 20),
                      _reasonSection(),
                      const SizedBox(height: 20),
                      _attachmentSection(),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text(
                      'Submit application',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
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

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _softPrimary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.work_outline_rounded,
            color: AppColors.primary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Apply for Leave',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Fill in the details below to submit your leave request.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => Navigator.pop(context),
          customBorder: const CircleBorder(),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFF2F2F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, size: 18, color: AppColors.textDark),
          ),
        ),
      ],
    );
  }

  Widget _leaveTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Leave type',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _softPrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 12,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Select the type of leave',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _typeCard(leaveTypeOptions[0])),
            const SizedBox(width: 10),
            Expanded(child: _typeCard(leaveTypeOptions[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _typeCard(leaveTypeOptions[2])),
            const SizedBox(width: 10),
            Expanded(child: _typeCard(leaveTypeOptions[3])),
          ],
        ),
      ],
    );
  }

  Widget _typeCard(LeaveTypeOption option) {
    final selected = option.code == _typeCode;
    return Material(
      color: selected ? _softPrimary : AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => setState(() => _typeCode = option.code),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(option.icon, color: option.color, size: 22),
                  const SizedBox(height: 10),
                  Text(
                    option.label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.grey,
                    ),
                  ),
                ],
              ),
              if (selected)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datesSection() {
    return Row(
      children: [
        Expanded(
          child: _dateField(
            label: 'From Date',
            value: _from,
            onTap: () => _pickDate(isFrom: true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _dateField(
            label: 'To Date',
            value: _to,
            onTap: () => _pickDate(isFrom: false),
          ),
        ),
      ],
    );
  }

  Widget _dateField({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _dateFormat.format(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade500),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _reasonSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Reason for leave',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reason,
          maxLines: 4,
          maxLength: 500,
          onChanged: (_) => setState(() => _reasonError = null),
          inputFormatters: [LengthLimitingTextInputFormatter(500)],
          decoration: InputDecoration(
            hintText: 'Reason for leave',
            hintStyle: TextStyle(color: Colors.grey.shade400),
            counterText: '${_reason.text.length}/500',
            counterStyle: const TextStyle(color: AppColors.grey, fontSize: 12),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: _reasonError == null ? AppColors.border : AppColors.red,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: _reasonError == null ? AppColors.primary : AppColors.red,
                width: 1.4,
              ),
            ),
            errorText: _reasonError,
          ),
        ),
      ],
    );
  }

  Future<void> _pickAttachment() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useRootNavigator: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9DEE3),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add attachment',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Choose an image from camera or gallery',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _attachmentSourceTile(
                  icon: Icons.photo_camera_outlined,
                  label: 'Camera',
                  onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
                ),
                const SizedBox(height: 8),
                _attachmentSourceTile(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !mounted) return;

    // Native camera/gallery will not start while the chooser sheet is
    // still dismissing over the leave sheet.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      final denied = e.code == 'camera_access_denied' ||
          e.code == 'photo_access_denied';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: Text(
            denied
                ? 'Permission denied. Allow camera or photos in Settings.'
                : 'Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}.',
          ),
        ),
      );
      return;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: Text(
            'Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}. Restart the app and try again.',
          ),
        ),
      );
      return;
    }
    if (picked == null || !mounted) return;
    final image = picked;

    final name = image.name;
    final ext = name.contains('.')
        ? name.split('.').last.toLowerCase()
        : '';
    const imageExts = {'jpg', 'jpeg', 'png', 'webp', 'heic', 'gif', 'bmp'};
    if (ext.isNotEmpty && !imageExts.contains(ext)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: const Text('Only image files can be attached.'),
        ),
      );
      return;
    }

    final length = await image.length();
    if (length > 5 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: const Text('Attachment must be 5 MB or smaller.'),
        ),
      );
      return;
    }

    final bytes = await image.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: const Text('Could not read the selected image.'),
        ),
      );
      return;
    }

    final pngBytes = await _encodePng(bytes);
    if (!mounted) return;
    if (pngBytes == null || pngBytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.red,
          content: const Text('Could not convert the image to PNG.'),
        ),
      );
      return;
    }

    final baseName = name.contains('.')
        ? name.substring(0, name.lastIndexOf('.'))
        : (name.isEmpty ? 'attachment' : name);

    setState(() {
      _attachmentName = '$baseName.png';
      _attachmentPath = image.path;
      _attachmentBytes = pngBytes;
    });
  }

  Future<Uint8List?> _encodePng(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Widget _attachmentSourceTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F6F8),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const Spacer(),
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attachment',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickAttachment,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6F8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.attach_file,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _attachmentName ?? 'Add attachment (image)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _attachmentName == null
                          ? AppColors.grey
                          : AppColors.textDark,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (_attachmentName != null)
                  InkWell(
                    onTap: () => setState(() {
                      _attachmentName = null;
                      _attachmentPath = null;
                      _attachmentBytes = null;
                    }),
                    child: Icon(
                      Icons.close,
                      size: 18,
                      color: Colors.grey.shade500,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
