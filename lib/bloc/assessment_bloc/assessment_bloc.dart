import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_service/auth_service.dart';
import '../../models/assessment.dart';
import '../../models/student_attendance.dart';
import '../../models/teacher_subject.dart';
import '../../service/base_service.dart';
import '../../utils/common_methods.dart';
import '../../utils/constants/app_strings.dart';
import 'assessment_bloc_model.dart';

class AssessmentBloc {
  AssessmentBloc({required this.service});

  final BaseService service;
  final StreamController<AssessmentBlocModel> _modelController =
      StreamController<AssessmentBlocModel>.broadcast();

  Stream<AssessmentBlocModel> get modelStream => _modelController.stream;
  AssessmentBlocModel _model = AssessmentBlocModel();
  AssessmentBlocModel get current => _model;

  String? _storageKey;

  void dispose() {
    _modelController.close();
  }

  void _updateWith({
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
    _model = _model.copyWith(
      isLoading: isLoading,
      assessments: assessments,
      subjects: subjects,
      roster: roster,
      formClass: formClass,
      typeFilter: typeFilter,
      clearType: clearType,
      error: error,
      clearError: clearError,
    );
    if (!_modelController.isClosed) _modelController.add(_model);
  }

  Future<void> load(BuildContext context) async {
    _updateWith(isLoading: true, clearError: true);
    await _loadSaved();
    _updateWith(isLoading: false);
    if (!context.mounted) return;
    await _loadSubjects(context);
    if (!context.mounted) return;
    await _loadStudents(context);
  }

  void selectType(String? type) {
    if (type == null) {
      _updateWith(clearType: true);
      return;
    }
    _updateWith(typeFilter: type);
  }

  Future<void> save(Assessment assessment) async {
    final withStudents = assessment.marks.isEmpty
        ? assessment.withRoster(_model.roster)
        : assessment;
    final next = [
      withStudents,
      ..._model.assessments.where((item) => item.id != withStudents.id),
    ];
    _updateWith(assessments: next, clearType: true, clearError: true);
    await _persist();
  }

  Future<void> updateMarks(String id, List<AssessmentMark> marks) async {
    final current = _model.byId(id);
    if (current == null) return;
    final next = [
      for (final item in _model.assessments)
        if (item.id == id) item.copyWith(marks: marks) else item,
    ];
    _updateWith(assessments: next);
    await _persist();
  }

  Future<void> delete(String id) async {
    _updateWith(
      assessments: _model.assessments.where((item) => item.id != id).toList(),
    );
    await _persist();
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(await _key());
      if (raw == null || raw.isEmpty) {
        _updateWith(assessments: const []);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _updateWith(assessments: const []);
        return;
      }
      final assessments = decoded
          .whereType<Map>()
          .map((item) => Assessment.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
          .toList();
      _updateWith(assessments: assessments);
    } catch (e) {
      debugPrint('assessments load $e');
      _updateWith(
        assessments: const [],
        error: 'Unable to load assessments saved on this device.',
      );
    }
  }

  Future<void> _loadSubjects(BuildContext context) async {
    try {
      final body = await teacherApiBody();
      if (!context.mounted) return;
      final response = await service.execute(
        context,
        teacherSubjects,
        method: Method.post,
        showLoading: false,
        showSnackBar: false,
        body: body,
      );
      if (response == null) return;
      _updateWith(subjects: TeacherSubject.parseResponse(response));
    } catch (e) {
      debugPrint('assessment subjects $e');
    }
  }

  Future<void> _loadStudents(BuildContext context) async {
    try {
      final user = teacher ?? await getUserInfo();
      final auth = await teacherApiBody();
      final grade = user?.formGrade?.trim() ?? '';
      final section = user?.formSection?.trim() ?? '';
      _updateWith(formClass: user?.formClass ?? '');
      if (grade.isEmpty || section.isEmpty || !context.mounted) return;

      final response = await service.execute(
        context,
        formStudents,
        method: Method.post,
        showLoading: false,
        showSnackBar: false,
        body: {
          'username': auth['username'] ?? user?.email ?? '',
          'auth_token': auth['auth_token'] ?? '',
          'grade': grade,
          'section': section,
          'date': DateFormat('dd-MM-yyyy').format(DateTime.now()),
        },
      );
      if (response == null) return;
      final roster = [
        for (final student in StudentAttendance.parseFormStudents(response))
          AssessmentMark(
            studentId: student.id,
            roll: student.roll,
            name: student.name,
          ),
      ];
      final synced = [
        for (final item in _model.assessments) item.withRoster(roster),
      ];
      final changed =
          synced.length != _model.assessments.length ||
          [
            for (var i = 0; i < synced.length; i++)
              synced[i].sameMarks(_model.assessments[i]),
          ].contains(false);
      _updateWith(roster: roster, assessments: synced);
      if (changed) await _persist();
    } catch (e) {
      debugPrint('assessment students $e');
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        await _key(),
        jsonEncode(_model.assessments.map((item) => item.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('assessments save $e');
    }
  }

  Future<String> _key() async {
    final existing = _storageKey;
    if (existing != null) return existing;
    final auth = await teacherApiBody();
    final id = '${auth['hrid'] ?? ''}_${auth['username'] ?? ''}';
    _storageKey = 'assessments_$id';
    return _storageKey!;
  }
}
