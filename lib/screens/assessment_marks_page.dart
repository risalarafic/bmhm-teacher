import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bloc/assessment_bloc/assessment_bloc.dart';
import '../bloc/assessment_bloc/assessment_bloc_model.dart';
import '../models/assessment.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import '../widgets/assessment/assessment_summary.dart';

class AssessmentMarksPage extends StatefulWidget {
  const AssessmentMarksPage({
    super.key,
    required this.bloc,
    required this.assessmentId,
  });

  final AssessmentBloc bloc;
  final String assessmentId;

  @override
  State<AssessmentMarksPage> createState() => _AssessmentMarksPageState();
}

class _AssessmentMarksPageState extends State<AssessmentMarksPage> {
  final List<TextEditingController> _scores = [];
  StreamSubscription<AssessmentBlocModel>? _subscription;
  bool _bound = false;
  bool _leaving = false;

  Assessment? get _assessment => widget.bloc.current.byId(widget.assessmentId);

  @override
  void initState() {
    super.initState();
    _bind(_assessment);
    _subscription = widget.bloc.modelStream.listen((model) {
      final assessment = model.byId(widget.assessmentId);
      if (assessment == null) {
        _leave();
        return;
      }
      if (!_bound && assessment.marks.isNotEmpty) {
        _bind(assessment);
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    for (final controller in _scores) {
      controller.dispose();
    }
    super.dispose();
  }

  void _bind(Assessment? assessment) {
    for (final controller in _scores) {
      controller.dispose();
    }
    _scores.clear();
    if (assessment == null) return;
    for (final mark in assessment.marks) {
      _scores.add(TextEditingController(text: mark.score?.toString() ?? ''));
    }
    _bound = assessment.marks.isNotEmpty;
  }

  Future<void> _save({required bool pop}) async {
    final assessment = _assessment;
    if (assessment == null) return;
    final marks = <AssessmentMark>[];
    for (var i = 0; i < assessment.marks.length; i++) {
      final text = i < _scores.length ? _scores[i].text.trim() : '';
      int? score;
      if (text.isNotEmpty) {
        score = int.tryParse(text);
        if (score == null || score > assessment.maxMarks) {
          showSnackBarMessage(
            'Marks cannot exceed ${assessment.maxMarks}.',
            context,
            AppColors.red,
          );
          return;
        }
      }
      marks.add(
        assessment.marks[i].copyWith(score: score, clearScore: score == null),
      );
    }

    final changed = !_sameScores(assessment.marks, marks);
    if (changed) await widget.bloc.updateMarks(assessment.id, marks);
    if (!mounted) return;
    if (changed) {
      showSnackBarMessage('Marks saved.', context, AppColors.primary);
    }
    if (pop) _leave();
  }

  void _leave() {
    if (!mounted || _leaving) return;
    setState(() => _leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  bool _sameScores(List<AssessmentMark> current, List<AssessmentMark> next) {
    if (current.length != next.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i].score != next[i].score) return false;
    }
    return true;
  }

  Future<void> _delete() async {
    final confirmed = await confirmDeleteAssessment(context);
    if (!confirmed || !mounted) return;
    await widget.bloc.delete(widget.assessmentId);
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AssessmentBlocModel>(
      stream: widget.bloc.modelStream,
      initialData: widget.bloc.current,
      builder: (context, snapshot) {
        final assessment = snapshot.data?.byId(widget.assessmentId);
        return PopScope(
          canPop: _leaving,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || _leaving) return;
            _save(pop: true);
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: Scaffold(
              backgroundColor: AppColors.bg,
              appBar: AppBar(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                leading: IconButton(
                  onPressed: () => _save(pop: true),
                  icon: const Icon(Icons.arrow_back),
                ),
                title: Text(
                  assessment?.title ?? 'Assessment',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                actions: [
                  IconButton(
                    onPressed: assessment == null ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              body: assessment == null
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        Expanded(child: _list(assessment)),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: () => _save(pop: false),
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
                                'Save marks',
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
      },
    );
  }

  Widget _list(Assessment assessment) {
    final subtitle = [
      assessment.type,
      assessment.subjectName,
      if (assessment.classLabel.isNotEmpty) assessment.classLabel,
      assessmentDateLabel(assessment.date),
    ].join(' · ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      children: [
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.grey,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        AssessmentSummary(assessment: _preview(assessment)),
        const SizedBox(height: 14),
        if (assessment.marks.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: Text(
              'No students in this form class yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.grey, fontSize: 14),
            ),
          )
        else
          for (var i = 0; i < assessment.marks.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MarkTile(
                mark: assessment.marks[i],
                maxMarks: assessment.maxMarks,
                controller: i < _scores.length ? _scores[i] : null,
                onChanged: () => setState(() {}),
              ),
            ),
      ],
    );
  }

  Assessment _preview(Assessment assessment) {
    if (_scores.length != assessment.marks.length) return assessment;
    return assessment.copyWith(
      marks: [
        for (var i = 0; i < assessment.marks.length; i++)
          assessment.marks[i].copyWith(
            score: int.tryParse(_scores[i].text.trim()),
            clearScore: _scores[i].text.trim().isEmpty,
          ),
      ],
    );
  }
}

class _MarkTile extends StatelessWidget {
  const _MarkTile({
    required this.mark,
    required this.maxMarks,
    required this.controller,
    required this.onChanged,
  });

  final AssessmentMark mark;
  final int maxMarks;
  final TextEditingController? controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final score = int.tryParse(controller?.text.trim() ?? '');
    final grade = assessmentGrade(
      controller == null || controller!.text.trim().isEmpty ? null : score,
      maxMarks,
    );
    final overMax = score != null && score > maxMarks;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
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
              mark.roll.toString().padLeft(2, '0'),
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
                  mark.name,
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
                  'ID: ${mark.studentId}',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(
                hintText: '—',
                isDense: true,
                filled: true,
                fillColor: AppColors.fieldBg,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: overMax ? AppColors.red : AppColors.border,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: overMax ? AppColors.red : AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 32,
            child: Text(
              grade,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: grade == 'F' ? AppColors.red : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
