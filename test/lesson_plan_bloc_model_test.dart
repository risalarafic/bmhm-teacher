import 'package:bmhm_teacher/bloc/lesson_plan_bloc/lesson_plan_bloc_model.dart';
import 'package:bmhm_teacher/models/lesson_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  LessonPlan plan({
    required String id,
    required String subject,
    required String classLabel,
    required String topic,
    required DateTime date,
  }) {
    return LessonPlan(
      id: id,
      subjectName: subject,
      classLabel: classLabel,
      topic: topic,
      date: date,
    );
  }

  test('school week starts on Sunday and covers five days', () {
    final model = LessonPlanBlocModel(
      isLoading: false,
      selectedDate: DateTime(2026, 11, 30),
    );

    expect(model.weekStart, DateTime(2026, 11, 29));
    expect(model.schoolDays, [
      DateTime(2026, 11, 29),
      DateTime(2026, 11, 30),
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 2),
      DateTime(2026, 12, 3),
    ]);
  });

  test('visible plans match the selected day and subject', () {
    final chemistry = plan(
      id: '1',
      subject: 'Chemistry',
      classLabel: 'G-IX - A',
      topic: 'Reactions',
      date: DateTime(2026, 11, 30),
    );
    final science = plan(
      id: '2',
      subject: 'G. Science',
      classLabel: 'G-VII - C',
      topic: 'Plants',
      date: DateTime(2026, 11, 30),
    );
    final later = plan(
      id: '3',
      subject: 'G. Science',
      classLabel: 'G-VII - C',
      topic: 'Acids',
      date: DateTime(2026, 12, 1),
    );
    final model = LessonPlanBlocModel(
      isLoading: false,
      selectedDate: DateTime(2026, 11, 30),
      subjectKey: chemistry.subjectKey,
      plans: [later, science, chemistry],
    );

    expect(model.visiblePlans, [chemistry]);
    expect(model.hasPlansOn(DateTime(2026, 11, 30)), isTrue);
    expect(model.hasPlansOn(DateTime(2026, 12, 1)), isFalse);
  });
}
