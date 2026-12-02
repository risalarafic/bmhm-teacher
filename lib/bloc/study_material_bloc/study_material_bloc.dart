import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../auth_service/auth_service.dart';
import '../../models/study_material.dart';
import '../../models/teacher_subject.dart';
import '../../service/base_service.dart';
import '../../utils/common_methods.dart';
import '../../utils/constants/app_strings.dart';
import 'study_material_bloc_model.dart';

class StudyMaterialBloc {
  StudyMaterialBloc({required this.service});

  final BaseService service;
  final StreamController<StudyMaterialBlocModel> _modelController =
      StreamController<StudyMaterialBlocModel>();

  Stream<StudyMaterialBlocModel> get modelStream => _modelController.stream;
  StudyMaterialBlocModel _model = StudyMaterialBlocModel();
  StudyMaterialBlocModel get current => _model;

  String? _storageKey;

  void dispose() {
    _modelController.close();
  }

  void _updateWith({
    bool? isLoading,
    List<StudyMaterial>? materials,
    List<TeacherSubject>? subjects,
    String? subjectKey,
    bool clearSubject = false,
    String? error,
    bool clearError = false,
  }) {
    _model = _model.copyWith(
      isLoading: isLoading,
      materials: materials,
      subjects: subjects,
      subjectKey: subjectKey,
      clearSubject: clearSubject,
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
  }

  void selectSubject(String? subjectKey) {
    if (subjectKey == null) {
      _updateWith(clearSubject: true);
      return;
    }
    _updateWith(subjectKey: subjectKey);
  }

  Future<void> save(StudyMaterial material, {String? sourcePath}) async {
    final stored = await _copyFile(material, sourcePath);
    final next = [
      stored,
      ..._model.materials.where((item) => item.id != stored.id),
    ];
    _updateWith(materials: next, clearSubject: true, clearError: true);
    await _persist();
  }

  Future<void> delete(StudyMaterial material) async {
    await _deleteFile(material.filePath);
    _updateWith(
      materials: _model.materials
          .where((item) => item.id != material.id)
          .toList(),
    );
    await _persist();
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(await _key());
      if (raw == null || raw.isEmpty) {
        _updateWith(materials: const []);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        _updateWith(materials: const []);
        return;
      }
      final materials = decoded
          .whereType<Map>()
          .map(
            (item) => StudyMaterial.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
          .toList();
      _updateWith(materials: materials);
    } catch (e) {
      debugPrint('study materials load $e');
      _updateWith(
        materials: const [],
        error: 'Unable to load study materials saved on this device.',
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
      debugPrint('study material subjects $e');
    }
  }

  Future<StudyMaterial> _copyFile(
    StudyMaterial material,
    String? sourcePath,
  ) async {
    if (sourcePath == null || sourcePath.isEmpty) return material;
    try {
      final source = File(sourcePath);
      if (!await source.exists()) return material;
      final root = await getApplicationDocumentsDirectory();
      final folder = Directory('${root.path}/study_materials');
      if (!await folder.exists()) await folder.create(recursive: true);
      final ext = _extension(
        material.fileName.isNotEmpty ? material.fileName : sourcePath,
      );
      final dest = File('${folder.path}/${material.id}$ext');
      await source.copy(dest.path);
      return material.copyWith(
        fileName: material.fileName.isNotEmpty
            ? material.fileName
            : dest.uri.pathSegments.last,
        filePath: dest.path,
      );
    } catch (e) {
      debugPrint('study material file $e');
      return material.copyWith(fileName: material.fileName, filePath: '');
    }
  }

  Future<void> _deleteFile(String path) async {
    if (path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('study material delete file $e');
    }
  }

  String _extension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    final ext = name.substring(dot).toLowerCase();
    if (ext.length > 8) return '';
    return ext;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        await _key(),
        jsonEncode(_model.materials.map((item) => item.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('study materials save $e');
    }
  }

  Future<String> _key() async {
    final existing = _storageKey;
    if (existing != null) return existing;
    final auth = await teacherApiBody();
    final id = '${auth['hrid'] ?? ''}_${auth['username'] ?? ''}';
    _storageKey = 'study_materials_$id';
    return _storageKey!;
  }
}
