import '../../models/assessment.dart';
import '../../models/teacher_subject.dart';

class AssessmentBlocModel {
  AssessmentBlocModel({
    this.isLoading = true,
    this.assessments = const [],
    this.subjects = const [],
    this.roster = const [],
    this.formClass = '',
    this.typeFilter,
    this.error,
  });

  final bool isLoading;
  final List<Assessment> assessments;
  final List<TeacherSubject> subjects;
  final List<AssessmentMark> roster;
  final String formClass;
  final String? typeFilter;
  final String? error;

  List<Assessment> get visibleAssessments {
    final items = assessments.where((item) {
      if (typeFilter != null && item.type != typeFilter) return false;
      return true;
    }).toList();
    items.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return items;
  }

  Assessment? byId(String id) {
    for (final item in assessments) {
      if (item.id == id) return item;
    }
    return null;
  }

  AssessmentBlocModel copyWith({
    bool? isLoading,
    List<Assessment>? assessments,
    List<TeacherSubject>? subjects,
    List<AssessmentMark>? roster,
    String? formClass,
    String? typeFilter,
    bool clearType = false,
    String? error,
    bool clearError = false,
  }) {
    return AssessmentBlocModel(
      isLoading: isLoading ?? this.isLoading,
      assessments: assessments ?? this.assessments,
      subjects: subjects ?? this.subjects,
      roster: roster ?? this.roster,
      formClass: formClass ?? this.formClass,
      typeFilter: clearType ? null : (typeFilter ?? this.typeFilter),
      error: clearError ? null : (error ?? this.error),
    );
  }
}
