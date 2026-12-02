import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/class_routine.dart';
import '../../models/lesson_plan.dart';
import '../../models/teacher_subject.dart';
import '../../utils/constants/colors.dart';

Future<LessonPlan?> showNewLessonPlanSheet(
  BuildContext context, {
  required DateTime initialDate,
  required List<TeacherSubject> subjects,
}) {
  return showModalBottomSheet<LessonPlan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (context) =>
        NewLessonPlanSheet(initialDate: initialDate, subjects: subjects),
  );
}

class NewLessonPlanSheet extends StatefulWidget {
  const NewLessonPlanSheet({
    super.key,
    required this.initialDate,
    required this.subjects,
  });

  final DateTime initialDate;
  final List<TeacherSubject> subjects;

  @override
  State<NewLessonPlanSheet> createState() => _NewLessonPlanSheetState();
}

class _NewLessonPlanSheetState extends State<NewLessonPlanSheet> {
  static final _dateFormat = DateFormat('EEE, d MMM yyyy');

  late DateTime _date;
  int? _subjectIndex;
  final _subjectName = TextEditingController();
  final _classLabel = TextEditingController();
  final _topic = TextEditingController();
  final _page = TextEditingController();
  final _objectives = TextEditingController();
  final _activities = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _date = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    if (widget.subjects.isNotEmpty) _subjectIndex = 0;
  }

  @override
  void dispose() {
    _subjectName.dispose();
    _classLabel.dispose();
    _topic.dispose();
    _page.dispose();
    _objectives.dispose();
    _activities.dispose();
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
                      const _FieldLabel('Subject'),
                      const SizedBox(height: 8),
                      if (widget.subjects.isNotEmpty)
                        _subjectChips()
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
                      const _FieldLabel('Topic'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _topic,
                        hint: 'What will you teach?',
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Textbook page'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _page,
                        hint: 'e.g. 42 or 12-14',
                        keyboardType: TextInputType.text,
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Objectives'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _objectives,
                        hint: 'What students should learn',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Class activities'),
                      const SizedBox(height: 8),
                      _textField(
                        controller: _activities,
                        hint: 'Discussion, practice, or homework in class',
                        maxLines: 3,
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
                      'Save lesson plan',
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
            Icons.edit_calendar_outlined,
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
                'New Lesson Plan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Plan the topic, page, and class work for a school day.',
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

  Widget _subjectChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < widget.subjects.length; i++)
          _SubjectChip(
            label: _subjectLabel(widget.subjects[i]),
            selected: _subjectIndex == i,
            onTap: () => setState(() => _subjectIndex = i),
          ),
      ],
    );
  }

  String _subjectLabel(TeacherSubject subject) {
    if (subject.classLabel.isEmpty) return subject.name;
    return '${subject.name} · ${subject.classLabel}';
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
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      selectableDayPredicate: (date) => ClassRoutine.apiWeekday(date) != null,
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
    final topic = _topic.text.trim();
    final TeacherSubject? selected = _subjectIndex == null
        ? null
        : widget.subjects[_subjectIndex!];
    final subjectName = (selected?.name ?? _subjectName.text).trim();
    final classLabel = (selected?.classLabel ?? _classLabel.text).trim();

    if (subjectName.isEmpty) {
      setState(() => _error = 'Enter a subject.');
      return;
    }
    if (topic.isEmpty) {
      setState(() => _error = 'Enter a topic.');
      return;
    }

    Navigator.pop(
      context,
      LessonPlan(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        subjectName: subjectName,
        classLabel: classLabel,
        topic: topic,
        date: _date,
        page: _page.text.trim(),
        objectives: _objectives.text.trim(),
        activities: _activities.text.trim(),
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

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({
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
