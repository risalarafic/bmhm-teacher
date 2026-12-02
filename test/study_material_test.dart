import 'package:bmhm_teacher/bloc/study_material_bloc/study_material_bloc_model.dart';
import 'package:bmhm_teacher/models/study_material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StudyMaterial item({
    required String id,
    required String subject,
    required String classLabel,
    required DateTime date,
    String fileName = '',
  }) {
    return StudyMaterial(
      id: id,
      title: id,
      subjectName: subject,
      classLabel: classLabel,
      date: date,
      fileName: fileName,
    );
  }

  test('file type comes from the attachment name', () {
    expect(
      item(
        id: '1',
        subject: 'Chemistry',
        classLabel: 'G-IX - A',
        date: DateTime(2026, 11, 30),
        fileName: 'notes.pdf',
      ).fileType,
      'pdf',
    );
    expect(
      item(
        id: '2',
        subject: 'Chemistry',
        classLabel: 'G-IX - A',
        date: DateTime(2026, 11, 30),
        fileName: 'board.jpg',
      ).fileType,
      'image',
    );
    expect(
      item(
        id: '3',
        subject: 'Chemistry',
        classLabel: 'G-IX - A',
        date: DateTime(2026, 11, 30),
      ).fileType,
      'note',
    );
  });

  test('subject filter keeps the newest match first', () {
    final older = item(
      id: 'older',
      subject: 'Chemistry',
      classLabel: 'G-IX - A',
      date: DateTime(2026, 11, 1),
    );
    final newer = item(
      id: 'newer',
      subject: 'Chemistry',
      classLabel: 'G-IX - A',
      date: DateTime(2026, 11, 30),
    );
    final science = item(
      id: 'science',
      subject: 'G. Science',
      classLabel: 'G-VII - C',
      date: DateTime(2026, 12, 1),
    );
    final model = StudyMaterialBlocModel(
      isLoading: false,
      subjectKey: newer.subjectKey,
      materials: [older, science, newer],
    );

    expect(model.visibleMaterials, [newer, older]);
  });
}
