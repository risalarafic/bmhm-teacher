import 'package:bmhm_teacher/bloc/assessment_bloc/assessment_bloc_model.dart';
import 'package:bmhm_teacher/models/assessment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Assessment sample({
    required String id,
    required String type,
    required DateTime date,
    List<AssessmentMark> marks = const [],
    int maxMarks = 20,
  }) {
    return Assessment(
      id: id,
      title: id,
      type: type,
      subjectName: 'Chemistry',
      classLabel: 'G-IX - A',
      date: date,
      maxMarks: maxMarks,
      marks: marks,
    );
  }

  test('average and grade ignore unmarked students', () {
    final assessment = sample(
      id: 'quiz',
      type: AssessmentTypes.quiz,
      date: DateTime(2026, 11, 30),
      marks: const [
        AssessmentMark(studentId: '1', roll: 1, name: 'Amina', score: 16),
        AssessmentMark(studentId: '2', roll: 2, name: 'Bilal', score: 10),
        AssessmentMark(studentId: '3', roll: 3, name: 'Chitra'),
      ],
    );

    expect(assessment.markedCount, 3 - 1);
    expect(assessment.average, 13);
    expect(assessment.highest, 16);
    expect(assessmentGrade(16, 20), 'A+');
    expect(assessmentGrade(10, 20), 'B');
    expect(assessmentGrade(null, 20), '—');
    expect(formatAssessmentAverage(13.5), '13.5');
  });

  test('type filter and roster keep existing scores', () {
    final quiz = sample(
      id: '1',
      type: AssessmentTypes.quiz,
      date: DateTime(2026, 11, 30),
      marks: const [
        AssessmentMark(studentId: '1', roll: 1, name: 'Amina', score: 18),
      ],
    );
    final oral = sample(
      id: '2',
      type: AssessmentTypes.oral,
      date: DateTime(2026, 12, 1),
    );
    final model = AssessmentBlocModel(
      isLoading: false,
      typeFilter: AssessmentTypes.quiz,
      assessments: [oral, quiz],
    );

    expect(model.visibleAssessments, [quiz]);

    final merged = quiz.withRoster(const [
      AssessmentMark(studentId: '1', roll: 1, name: 'Amina'),
      AssessmentMark(studentId: '4', roll: 2, name: 'Danish'),
    ]);
    expect(merged.marks.map((mark) => mark.score).toList(), [18, null]);
    expect(merged.sameMarks(quiz), isFalse);
  });
}
