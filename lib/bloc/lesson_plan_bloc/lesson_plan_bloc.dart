import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_service/auth_service.dart';
import '../../models/class_routine.dart';
import '../../models/lesson_plan.dart';
import '../../models/teacher_subject.dart';
import '../../service/base_service.dart';
import '../../utils/common_methods.dart';
import '../../utils/constants/app_strings.dart';
import 'lesson_plan_bloc_model.dart';

class LessonPlanBloc {
  LessonPlanBloc({required this.service});

  final BaseService service;
  final StreamController<LessonPlanBlocModel> _modelController =
      StreamController<LessonPlanBlocModel>();

  Stream<LessonPlanBlocModel> get modelStream => _modelController.stream;
  LessonPlanBlocModel _model = LessonPlanBlocModel(
    selectedDate: _initialSchoolDate(DateTime.now()),
  );
  LessonPlanBlocModel get current => _model;

  String? _storageKey;

  void dispose() {
    _modelController.close();
  }

  void _updateWith({
    bool? isLoading,
    List<LessonPlan>? plans,
    List<TeacherSubject>? subjects,
    DateTime? selectedDate,
    String? subjectKey,
    bool clearSubject = false,
    String? error,
    bool clearError = false,
  }) {
    _model = _model.copyWith(
      isLoading: isLoading,
      plans: plans,
      subjects: subjects,
      selectedDate: selectedDate,
      subjectKey: subjectKey,
      clearSubject: clearSubject,
      error: error,
      clearError: clearError,
    );
    _modelController.add(_model);
  }

  Future<void> load(BuildContext context) async {
    _updateWith(isLoading: true, clearError: true);
    await _loadPlans();
    _updateWith(isLoading: false);
    if (!context.mounted) return;
    await _loadSubjects(context);
  }

  void selectDate(DateTime date) {
    final schoolDay = ClassRoutine.apiWeekday(date);
    if (schoolDay == null) return;
    _updateWith(selectedDate: DateTime(date.year, date.month, date.day));
  }

  void shiftWeek(int delta) {
    if (delta == 0) return;
    final next = _model.selectedDate.add(Duration(days: 7 * delta));
    selectDate(next);
  }

  void selectSubject(String? subjectKey) {
    if (subjectKey == null) {
      _updateWith(clearSubject: true);
      return;
    }
    _updateWith(subjectKey: subjectKey);
  }

  Future<void> save(LessonPlan plan) async {
    final next = [plan, ..._model.plans.where((item) => item.id != plan.id)];
    _updateWith(
      plans: next,
      selectedDate: DateTime(plan.date.year, plan.date.month, plan.date.day),
      clearSubject: true,
      clearError: true,
    );
    await _persist();
  }

  Future<void> delete(String id) async {
    _updateWith(plans: _model.plans.where((item) => item.id != id).toList());
    await _persist();
  }

  Future<void> _loadPlans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _key();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) {
        _updateWith(plans: const []);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _updateWith(plans: const []);
        return;
      }
      final plans = decoded
          .whereType<Map>()
          .map((item) => LessonPlan.fromJson(Map<String, dynamic>.from(item)))
          .where((item) => item.id.isNotEmpty && item.topic.isNotEmpty)
          .toList();
      _updateWith(plans: plans);
    } catch (e) {
      debugPrint('lesson plans load $e');
      _updateWith(
        plans: const [],
        error: 'Unable to load lesson plans saved on this device.',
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
      debugPrint('lesson plan subjects $e');
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _key();
      final encoded = jsonEncode(
        _model.plans.map((item) => item.toJson()).toList(),
      );
      await prefs.setString(key, encoded);
    } catch (e) {
      debugPrint('lesson plans save $e');
    }
  }

  Future<String> _key() async {
    final existing = _storageKey;
    if (existing != null) return existing;
    final auth = await teacherApiBody();
    final id = '${auth['hrid'] ?? ''}_${auth['username'] ?? ''}';
    _storageKey = 'lesson_plans_$id';
    return _storageKey!;
  }

  static DateTime _initialSchoolDate(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    if (ClassRoutine.apiWeekday(day) != null) return day;
    if (day.weekday == DateTime.friday) {
      return day.add(const Duration(days: 2));
    }
    return day.add(const Duration(days: 1));
  }
}
