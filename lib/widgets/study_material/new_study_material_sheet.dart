import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/study_material.dart';
import '../../models/teacher_subject.dart';
import '../../utils/constants/colors.dart';
import 'study_material_card.dart';

class NewStudyMaterialResult {
  const NewStudyMaterialResult({required this.material, this.sourcePath});

  final StudyMaterial material;
  final String? sourcePath;
}

Future<NewStudyMaterialResult?> showNewStudyMaterialSheet(
  BuildContext context, {
  required List<TeacherSubject> subjects,
  required String formClass,
}) {
  return Navigator.of(context).push<NewStudyMaterialResult>(
    MaterialPageRoute(
      builder: (context) =>
          NewStudyMaterialSheet(subjects: subjects, formClass: formClass),
    ),
  );
}

class NewStudyMaterialSheet extends StatefulWidget {
  const NewStudyMaterialSheet({
    super.key,
    required this.subjects,
    required this.formClass,
  });

  final List<TeacherSubject> subjects;
  final String formClass;

  @override
  State<NewStudyMaterialSheet> createState() => _NewStudyMaterialSheetState();
}

class _NewStudyMaterialSheetState extends State<NewStudyMaterialSheet> {
  static const _filesChannel = MethodChannel('com.bmhm.bmhm_teacher/files');
  int? _subjectIndex;
  final _title = TextEditingController();
  final _subjectName = TextEditingController();
  final _classLabel = TextEditingController();
  final _description = TextEditingController();
  String? _fileName;
  String? _sourcePath;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.subjects.isNotEmpty) _subjectIndex = 0;
    _classLabel.text = widget.formClass;
  }

  @override
  void dispose() {
    _title.dispose();
    _subjectName.dispose();
    _classLabel.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'New Study Material',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add a note or file for one of your classes.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.grey,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _FieldLabel('Title'),
                  const SizedBox(height: 8),
                  _textField(controller: _title, hint: 'e.g. Chapter 4 notes'),
                  const SizedBox(height: 16),
                  const _FieldLabel('Subject'),
                  const SizedBox(height: 8),
                  if (widget.subjects.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < widget.subjects.length; i++)
                          _Chip(
                            label: _subjectLabel(widget.subjects[i]),
                            selected: _subjectIndex == i,
                            onTap: () => setState(() => _subjectIndex = i),
                          ),
                      ],
                    )
                  else ...[
                    _textField(controller: _subjectName, hint: 'Subject name'),
                    const SizedBox(height: 10),
                    _textField(
                      controller: _classLabel,
                      hint: 'Class, e.g. G-IX - A',
                    ),
                  ],
                  const SizedBox(height: 16),
                  const _FieldLabel('Description'),
                  const SizedBox(height: 8),
                  _textField(
                    controller: _description,
                    hint: 'What should students use this for?',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('File'),
                  const SizedBox(height: 8),
                  _attachment(),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Save material',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attachment() {
    final name = _fileName;
    final type = StudyMaterial(
      id: 'draft',
      title: 'draft',
      subjectName: '',
      classLabel: '',
      date: DateTime.now(),
      fileName: name ?? '',
    ).fileType;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.fieldBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: _pickFile,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      name == null
                          ? Icons.upload_file_outlined
                          : studyMaterialIcon(type),
                      color: name == null
                          ? AppColors.primary
                          : studyMaterialColor(type),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name ?? 'Upload a file',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: name == null
                                  ? AppColors.grey
                                  : AppColors.textDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name == null
                                ? 'PDF, DOC, PPT, XLS, or image'
                                : 'Tap to replace this file',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (name != null)
            IconButton(
              onPressed: () => setState(() {
                _fileName = null;
                _sourcePath = null;
              }),
              icon: const Icon(Icons.close, size: 18, color: AppColors.grey),
            ),
        ],
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.grey, fontSize: 14),
        filled: true,
        fillColor: AppColors.fieldBg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }

  String _subjectLabel(TeacherSubject subject) {
    if (subject.classLabel.isEmpty) return subject.name;
    return '${subject.name} · ${subject.classLabel}';
  }

  Future<void> _pickFile() async {
    try {
      final picked = await _filesChannel.invokeMapMethod<String, dynamic>('pickFile');
      if (!mounted || picked == null) return;
      final path = picked['path']?.toString() ?? '';
      final name = picked['name']?.toString() ?? '';
      if (path.isEmpty) {
        setState(() => _error = 'Could not read that file. Please try another.');
        return;
      }
      setState(() {
        _sourcePath = path;
        _fileName = name.isEmpty ? path.split('/').last : name;
        _error = null;
      });
    } on PlatformException catch (e) {
      debugPrint('file picker ${e.code} ${e.message}');
      if (!mounted) return;
      setState(() => _error = 'Could not open the file picker.');
    } catch (e) {
      debugPrint('file picker $e');
      if (!mounted) return;
      setState(() => _error = 'Could not open the file picker.');
    }
  }

  void _save() {
    final title = _title.text.trim();
    final selected = _subjectIndex == null
        ? null
        : widget.subjects[_subjectIndex!];
    final subjectName = (selected?.name ?? _subjectName.text).trim();
    final classLabel = selected == null
        ? _classLabel.text.trim()
        : (selected.classLabel.isNotEmpty
              ? selected.classLabel
              : widget.formClass);
    final today = DateTime.now();

    if (title.isEmpty) {
      setState(() => _error = 'Enter a title.');
      return;
    }
    if (subjectName.isEmpty) {
      setState(() => _error = 'Enter a subject.');
      return;
    }

    Navigator.pop(
      context,
      NewStudyMaterialResult(
        sourcePath: _sourcePath,
        material: StudyMaterial(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: title,
          subjectName: subjectName,
          classLabel: classLabel,
          description: _description.text.trim(),
          date: DateTime(today.year, today.month, today.day),
          fileName: _fileName ?? '',
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.yellowSoft : AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.primary : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
