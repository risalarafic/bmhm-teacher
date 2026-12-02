import '../../models/lesson_plan.dart';
import '../../models/teacher_subject.dart';

class LessonPlanBlocModel {
  LessonPlanBlocModel({
    this.isLoading = true,
    this.plans = const [],
    this.subjects = const [],
    DateTime? selectedDate,
    this.subjectKey,
    this.error,
  }) : selectedDate = selectedDate ?? DateTime.now();

  final bool isLoading;
  final List<LessonPlan> plans;
  final List<TeacherSubject> subjects;
  final DateTime selectedDate;
  final String? subjectKey;
  final String? error;

  DateTime get weekStart {
    final day = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final delta = day.weekday % 7;
    return day.subtract(Duration(days: delta));
  }

  List<DateTime> get schoolDays =>
      List.generate(5, (index) => weekStart.add(Duration(days: index)));

  List<LessonPlan> get visiblePlans {
    final day = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final items = plans.where((plan) {
      final planDay = DateTime(plan.date.year, plan.date.month, plan.date.day);
      if (planDay != day) return false;
      if (subjectKey != null && plan.subjectKey != subjectKey) return false;
      return true;
    }).toList();
    items.sort(
      (a, b) => a.topic.toLowerCase().compareTo(b.topic.toLowerCase()),
    );
    return items;
  }

  bool hasPlansOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return plans.any((plan) {
      final planDay = DateTime(plan.date.year, plan.date.month, plan.date.day);
      if (planDay != day) return false;
      if (subjectKey != null && plan.subjectKey != subjectKey) return false;
      return true;
    });
  }

  LessonPlanBlocModel copyWith({
    bool? isLoading,
    List<LessonPlan>? plans,
    List<TeacherSubject>? subjects,
    DateTime? selectedDate,
    String? subjectKey,
    bool clearSubject = false,
    String? error,
    bool clearError = false,
  }) {
    return LessonPlanBlocModel(
      isLoading: isLoading ?? this.isLoading,
      plans: plans ?? this.plans,
      subjects: subjects ?? this.subjects,
      selectedDate: selectedDate ?? this.selectedDate,
      subjectKey: clearSubject ? null : (subjectKey ?? this.subjectKey),
      error: clearError ? null : (error ?? this.error),
    );
  }
}
