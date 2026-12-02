import '../../models/study_material.dart';
import '../../models/teacher_subject.dart';

class StudyMaterialBlocModel {
  StudyMaterialBlocModel({
    this.isLoading = true,
    this.materials = const [],
    this.subjects = const [],
    this.subjectKey,
    this.error,
  });

  final bool isLoading;
  final List<StudyMaterial> materials;
  final List<TeacherSubject> subjects;
  final String? subjectKey;
  final String? error;

  List<StudyMaterial> get visibleMaterials {
    final items = materials.where((item) {
      if (subjectKey != null && item.subjectKey != subjectKey) return false;
      return true;
    }).toList();
    items.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return items;
  }

  StudyMaterialBlocModel copyWith({
    bool? isLoading,
    List<StudyMaterial>? materials,
    List<TeacherSubject>? subjects,
    String? subjectKey,
    bool clearSubject = false,
    String? error,
    bool clearError = false,
  }) {
    return StudyMaterialBlocModel(
      isLoading: isLoading ?? this.isLoading,
      materials: materials ?? this.materials,
      subjects: subjects ?? this.subjects,
      subjectKey: clearSubject ? null : (subjectKey ?? this.subjectKey),
      error: clearError ? null : (error ?? this.error),
    );
  }
}
