import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/attendance/attendance_picker_sheet.dart';
import 'student_profile_page.dart';

class ResultPage extends StatefulWidget {
  const ResultPage({super.key});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  static const _exams = [
    AttendancePickerOption(value: 'first', label: 'First Term'),
    AttendancePickerOption(value: 'half', label: 'Half Yearly'),
    AttendancePickerOption(value: 'annual', label: 'Annual'),
  ];

  static const _subjects = [
    AttendancePickerOption(value: 'chem_ix_a', label: 'Chemistry • G-IX - A'),
    AttendancePickerOption(value: 'chem_ix_b', label: 'Chemistry • G-IX - B'),
    AttendancePickerOption(value: 'gs_vii_c', label: 'G. Science • G-VII - C'),
    AttendancePickerOption(value: 'gs_viii_a', label: 'G. Science • G-VIII - A'),
    AttendancePickerOption(value: 'gs_viii_b', label: 'G. Science • G-VIII - B'),
    AttendancePickerOption(value: 'gs_x_c', label: 'G. Science • G-X - C'),
    AttendancePickerOption(value: 'gs_x_d', label: 'G. Science • G-X - D'),
    AttendancePickerOption(value: 'chem1_xii_a', label: 'Chem I • G-XII - A'),
  ];

  static const _demoStudents = [
    (name: 'Ahmed Rahman', id: '2401'),
    (name: 'Fatima Begum', id: '2402'),
    (name: 'Hasan Chowdhury', id: '2403'),
    (name: 'Nusrat Jahan', id: '2404'),
    (name: 'Rafiul Islam', id: '2405'),
    (name: 'Samira Akter', id: '2406'),
    (name: 'Tanvir Hossain', id: '2407'),
    (name: 'Zara Khan', id: '2408'),
  ];

  String? _exam;
  String? _subject;
  var _submitted = false;

  late final TextEditingController _subjectiveMax;
  late final TextEditingController _mcqMax;
  late final TextEditingController _practicalMax;
  final _students = <_StudentMarks>[];

  String get _examLabel =>
      _exams.where((item) => item.value == _exam).firstOrNull?.label ?? '';

  String get _subjectLabel =>
      _subjects.where((item) => item.value == _subject).firstOrNull?.label ?? '';

  bool get _hasSelection => _exam != null && _subject != null;

  int get _subjectiveMaxVal => int.tryParse(_subjectiveMax.text) ?? 0;
  int get _mcqMaxVal => int.tryParse(_mcqMax.text) ?? 0;
  int get _practicalMaxVal => int.tryParse(_practicalMax.text) ?? 0;
  int get _totalMax => _subjectiveMaxVal + _mcqMaxVal + _practicalMaxVal;

  String get _classLabel {
    if (!_subjectLabel.contains('•')) return _subjectLabel;
    return _subjectLabel.split('•').last.trim();
  }

  @override
  void initState() {
    super.initState();
    _subjectiveMax = TextEditingController(text: '25');
    _mcqMax = TextEditingController(text: '25');
    _practicalMax = TextEditingController(text: '25');
    for (final controller in [_subjectiveMax, _mcqMax, _practicalMax]) {
      controller.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _subjectiveMax.dispose();
    _mcqMax.dispose();
    _practicalMax.dispose();
    for (final student in _students) {
      student.dispose();
    }
    super.dispose();
  }

  Future<void> _pickExam() async {
    final selected = await showAttendancePickerSheet(
      context,
      title: 'Select exam',
      icon: Icons.assignment_turned_in_outlined,
      boxedIcon: false,
      options: _exams,
    );
    if (selected == null || selected == _exam) return;
    setState(() {
      _exam = selected;
      _submitted = false;
    });
    _loadStudentsIfReady();
  }

  Future<void> _pickSubject() async {
    final selected = await showAttendancePickerSheet(
      context,
      title: 'Select subject',
      icon: Icons.menu_book_outlined,
      boxedIcon: false,
      options: _subjects,
    );
    if (selected == null || selected == _subject) return;
    setState(() {
      _subject = selected;
      _submitted = false;
    });
    _loadStudentsIfReady();
  }

  void _loadStudentsIfReady() {
    if (!_hasSelection) return;
    for (final student in _students) {
      student.dispose();
    }
    _students
      ..clear()
      ..addAll([
        for (var i = 0; i < _demoStudents.length; i++)
          _StudentMarks(
            roll: i + 1,
            name: _demoStudents[i].name,
            studentId: _demoStudents[i].id,
          ),
      ]);
    setState(() {});
  }

  void _openStudent(_StudentMarks student) {
    open(
      context,
      StudentProfilePage(
        name: student.name,
        classLabel: _classLabel,
        roll: student.roll,
        guardianName: 'Mr. ${student.name.split(' ').last.toUpperCase()}',
      ),
    );
  }

  void _submit() {
    for (final student in _students) {
      if (student.subjectiveValue > _subjectiveMaxVal ||
          student.mcqValue > _mcqMaxVal ||
          student.practicalValue > _practicalMaxVal) {
        showSnackBarMessage(
          'Marks cannot exceed the maximum for each part.',
          context,
          AppColors.red,
        );
        return;
      }
    }
    setState(() => _submitted = true);
    showSnackBarMessage('Results submitted.', context, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'Result',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _FilterCard(
                examLabel: _examLabel,
                subjectLabel: _subjectLabel,
                subjectiveMax: _subjectiveMax,
                mcqMax: _mcqMax,
                practicalMax: _practicalMax,
                totalMax: _totalMax,
                enabled: !_submitted,
                onExamTap: _pickExam,
                onSubjectTap: _pickSubject,
              ),
            ),
            if (_hasSelection) ...[
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: _students.length,
                  itemBuilder: (context, index) {
                    final student = _students[index];
                    return _StudentMarksTile(
                      student: student,
                      subjectiveMax: _subjectiveMaxVal,
                      mcqMax: _mcqMaxVal,
                      practicalMax: _practicalMaxVal,
                      totalMax: _totalMax,
                      enabled: !_submitted,
                      onChanged: () => setState(() {}),
                      onTap: () => _openStudent(student),
                    );
                  },
                ),
              ),
              if (_submitted)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Text(
                    'Results already submitted. Editing is locked.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.grey,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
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
                      icon: const Icon(Icons.check, size: 20),
                      label: const Text(
                        'Submit results',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
            ] else
              const Expanded(
                child: Center(
                  child: Text(
                    'Select exam and subject to enter marks.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.grey,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StudentMarks {
  _StudentMarks({
    required this.roll,
    required this.name,
    required this.studentId,
  });

  final int roll;
  final String name;
  final String studentId;
  final subjective = TextEditingController();
  final mcq = TextEditingController();
  final practical = TextEditingController();

  int get subjectiveValue => int.tryParse(subjective.text.trim()) ?? 0;
  int get mcqValue => int.tryParse(mcq.text.trim()) ?? 0;
  int get practicalValue => int.tryParse(practical.text.trim()) ?? 0;
  int get total => subjectiveValue + mcqValue + practicalValue;

  bool get hasMarks =>
      subjective.text.trim().isNotEmpty ||
      mcq.text.trim().isNotEmpty ||
      practical.text.trim().isNotEmpty;

  String gradeFor(int totalMax) {
    if (totalMax <= 0 || !hasMarks) return '—';
    final percent = (total / totalMax) * 100;
    if (percent >= 80) return 'A+';
    if (percent >= 70) return 'A';
    if (percent >= 60) return 'A-';
    if (percent >= 50) return 'B';
    if (percent >= 40) return 'C';
    if (percent >= 33) return 'D';
    return 'F';
  }

  bool passedFor(int totalMax) {
    if (totalMax <= 0 || !hasMarks) return false;
    return (total / totalMax) * 100 >= 33;
  }

  void dispose() {
    subjective.dispose();
    mcq.dispose();
    practical.dispose();
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.examLabel,
    required this.subjectLabel,
    required this.subjectiveMax,
    required this.mcqMax,
    required this.practicalMax,
    required this.totalMax,
    required this.enabled,
    required this.onExamTap,
    required this.onSubjectTap,
  });

  final String examLabel;
  final String subjectLabel;
  final TextEditingController subjectiveMax;
  final TextEditingController mcqMax;
  final TextEditingController practicalMax;
  final int totalMax;
  final bool enabled;
  final VoidCallback onExamTap;
  final VoidCallback onSubjectTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Exam'),
          const SizedBox(height: 8),
          _SelectBox(
            icon: Icons.assignment_turned_in_outlined,
            value: examLabel,
            placeholder: 'Select exam',
            onTap: onExamTap,
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Subject / Class'),
          const SizedBox(height: 8),
          _SelectBox(
            icon: Icons.menu_book_outlined,
            value: subjectLabel,
            placeholder: 'Select subject',
            onTap: onSubjectTap,
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Max marks (per part)'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MaxMarkField(
                  label: 'Subjective',
                  controller: subjectiveMax,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MaxMarkField(
                  label: 'MCQ',
                  controller: mcqMax,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MaxMarkField(
                  label: 'Practical',
                  controller: practicalMax,
                  enabled: enabled,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Total out of $totalMax',
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColors.primary,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SelectBox extends StatelessWidget {
  const _SelectBox({
    required this.icon,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value.isNotEmpty;
    return Material(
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
              Icon(icon, size: 22, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hasValue ? value : placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    color: hasValue ? AppColors.textDark : AppColors.grey,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaxMarkField extends StatelessWidget {
  const _MaxMarkField({
    required this.label,
    required this.controller,
    required this.enabled,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.grey,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 42,
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            onChanged: (_) => onChanged?.call(),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              filled: true,
              fillColor: AppColors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StudentMarksTile extends StatelessWidget {
  const _StudentMarksTile({
    required this.student,
    required this.subjectiveMax,
    required this.mcqMax,
    required this.practicalMax,
    required this.totalMax,
    required this.enabled,
    required this.onChanged,
    required this.onTap,
  });

  final _StudentMarks student;
  final int subjectiveMax;
  final int mcqMax;
  final int practicalMax;
  final int totalMax;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final grade = student.gradeFor(totalMax);
    final passed = student.passedFor(totalMax);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.yellowSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    student.roll.toString().padLeft(2, '0'),
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${student.studentId}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      student.hasMarks ? '${student.total}/$totalMax' : '—/$totalMax',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _GradeBadge(grade: grade, passed: passed),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MaxMarkField(
                  label: 'Subjective',
                  controller: student.subjective,
                  enabled: enabled && subjectiveMax > 0,
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MaxMarkField(
                  label: 'MCQ',
                  controller: student.mcq,
                  enabled: enabled && mcqMax > 0,
                  onChanged: onChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MaxMarkField(
                  label: 'Practical',
                  controller: student.practical,
                  enabled: enabled && practicalMax > 0,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.grade, required this.passed});

  final String grade;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    if (grade == '—') {
      return const SizedBox.shrink();
    }
    final color = passed ? AppColors.primary : AppColors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        grade,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
