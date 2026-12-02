import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/assessment.dart';
import '../../models/teacher_subject.dart';
import '../../utils/constants/colors.dart';

Future<Assessment?> showNewAssessmentSheet(
  BuildContext context, {
  required List<TeacherSubject> subjects,
  required String formClass,
  required List<AssessmentMark> roster,
}) {
  return showModalBottomSheet<Assessment>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) => NewAssessmentSheet(
      subjects: subjects,
      formClass: formClass,
      roster: roster,
    ),
  );
}

class NewAssessmentSheet extends StatefulWidget {
  const NewAssessmentSheet({
    super.key,
    required this.subjects,
    required this.formClass,
    required this.roster,
  });

  final List<TeacherSubject> subjects;
  final String formClass;
  final List<AssessmentMark> roster;

  @override
  State<NewAssessmentSheet> createState() => _NewAssessmentSheetState();
}

class _NewAssessmentSheetState extends State<NewAssessmentSheet> {
  static final _dateFormat = DateFormat('EEE, d MMM yyyy');

  String _type = AssessmentTypes.classTest;
  int? _subjectIndex;
  late DateTime _date;
  final _title = TextEditingController();
  final _subjectName = TextEditingController();
  final _classLabel = TextEditingController();
  final _maxMarks = TextEditingController(text: '20');
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _date = DateTime(today.year, today.month, today.day);
    if (widget.subjects.isNotEmpty) _subjectIndex = 0;
    _classLabel.text = widget.formClass;
  }

  @override
  void dispose() {
    _title.dispose();
    _subjectName.dispose();
    _classLabel.dispose();
    _maxMarks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(),
                      const SizedBox(height: 18),
                      const _FieldLabel('Type'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in AssessmentTypes.values)
                            _TypeChip(
                              label: type,
                              selected: _type == type,
                              onTap: () => setState(() => _type = type),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Title'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _title,
                        hint: 'e.g. Chapter 4 class test',
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Subject'),
                      const SizedBox(height: 8),
                      if (widget.subjects.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < widget.subjects.length; i++)
                              _TypeChip(
                                label: _subjectLabel(widget.subjects[i]),
                                selected: _subjectIndex == i,
                                onTap: () => setState(() => _subjectIndex = i),
                              ),
                          ],
                        )
                      else ...[
                        _textField(
                          controller: _subjectName,
                          hint: 'Subject name',
                        ),
                        const SizedBox(height: 10),
                        _textField(
                          controller: _classLabel,
                          hint: 'Class, e.g. G-IX - A',
                        ),
                      ],
                      const SizedBox(height: 16),
                      const _FieldLabel('Date'),
                      const SizedBox(height: 8),
                      _dateField(),
                      const SizedBox(height: 16),
                      const _FieldLabel('Maximum marks'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _maxMarks,
                        hint: '20',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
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
              Padding(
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
                      'Save assessment',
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
            color: AppColors.yellowSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.fact_check_outlined,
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
                'New Assessment',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Record a class test, quiz, project, or oral mark.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.grey,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () => Navigator.pop(context),
          customBorder: const CircleBorder(),
          child: Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Color(0xFFF2F2F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, size: 18, color: AppColors.textDark),
          ),
        ),
      ],
    );
  }

  Widget _dateField() {
    return Material(
      color: AppColors.fieldBg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _pickDate,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(
                _dateFormat.format(_date),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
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
      _date = DateTime(picked.year, picked.month, picked.day);
    });
  }

  void _save() {
    final title = _title.text.trim();
    final maxMarks = int.tryParse(_maxMarks.text.trim()) ?? 0;
    final selected = _subjectIndex == null
        ? null
        : widget.subjects[_subjectIndex!];
    final subjectName = (selected?.name ?? _subjectName.text).trim();
    final classLabel = selected == null
        ? _classLabel.text.trim()
        : (selected.classLabel.isNotEmpty
              ? selected.classLabel
              : widget.formClass);

    if (title.isEmpty) {
      setState(() => _error = 'Enter a title.');
      return;
    }
    if (subjectName.isEmpty) {
      setState(() => _error = 'Enter a subject.');
      return;
    }
    if (maxMarks <= 0) {
      setState(() => _error = 'Enter a maximum mark greater than 0.');
      return;
    }

    Navigator.pop(
      context,
      Assessment(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        type: _type,
        subjectName: subjectName,
        classLabel: classLabel,
        date: _date,
        maxMarks: maxMarks,
        marks: [
          for (final student in widget.roster)
            AssessmentMark(
              studentId: student.studentId,
              roll: student.roll,
              name: student.name,
            ),
        ],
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

class _TypeChip extends StatelessWidget {
  const _TypeChip({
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
