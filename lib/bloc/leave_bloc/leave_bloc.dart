import 'dart:async';

import 'package:flutter/material.dart';

import '../../auth_service/auth_service.dart';
import '../../models/leave_application.dart';
import '../../service/base_service.dart';
import '../../utils/common_methods.dart';
import '../../utils/constants/app_strings.dart';
import 'leave_bloc_model.dart';

class LeaveBloc {
  LeaveBloc({required this.service});

  final BaseService service;
  final StreamController<LeaveBlocModel> _modelController =
      StreamController<LeaveBlocModel>.broadcast();

  Stream<LeaveBlocModel> get modelStream => _modelController.stream;
  LeaveBlocModel _model = LeaveBlocModel();
  LeaveBlocModel get current => _model;

  void dispose() {
    _modelController.close();
  }

  void _updateWith({
    bool? isLoading,
    bool? isSubmitting,
    List<LeaveApplication>? applications,
    String? error,
    bool clearError = false,
  }) {
    _model = _model.copyWith(
      isLoading: isLoading,
      isSubmitting: isSubmitting,
      applications: applications,
      error: error,
      clearError: clearError,
    );
    _modelController.add(_model);
  }

  Future<void> load(BuildContext context) async {
    _updateWith(isLoading: true, clearError: true);
    try {
      final auth = await teacherApiBody();
      if (!context.mounted) return;
      final response = await service.execute(
        context,
        teacherLeaves,
        method: Method.post,
        showLoading: false,
        showSnackBar: false,
        body: {
          'username': auth['username'] ?? '',
          'auth_token': auth['auth_token'] ?? '',
          'hrid': auth['hrid'] ?? '',
        },
      );
      if (response == null) {
        _updateWith(
          isLoading: false,
          applications: const [],
          error: 'Unable to load leave applications. Please try again.',
        );
        return;
      }
      _updateWith(
        isLoading: false,
        applications: LeaveApplication.parseResponse(response),
        clearError: true,
      );
    } catch (e) {
      debugPrint('teacherleaves $e');
      _updateWith(
        isLoading: false,
        applications: const [],
        error: 'Unable to load leave applications. Please try again.',
      );
    }
  }

  Future<bool> apply(BuildContext context, LeaveApplication application) async {
    _updateWith(isSubmitting: true, clearError: true);
    try {
      final auth = await teacherApiBody();
      if (!context.mounted) return false;
      final fields = application.toRequestBody(
        username: auth['username'] ?? '',
        authToken: auth['auth_token'] ?? '',
        hrid: auth['hrid']?.toString(),
      );
      debugPrint('applyleave body $fields bytes ${application.attachmentBytes?.length}');

      final fileBytes = application.attachmentBytes;
      if (fileBytes != null && fileBytes.isNotEmpty) {
        fields['bytes'] = fileBytes.length.toString();
      }

      final response = await service.executeDioMultipart(
        context,
        applyLeave,
        fields: fields,
        fileBytes: fileBytes,
        fileField: 'img',
        filename: _pngFilename(application.attachmentName),
        showLoading: true,
      );

      if (!context.mounted) return false;
      if (response == null) {
        _updateWith(isSubmitting: false);
        return false;
      }

      final created = LeaveApplication.parseResponse(response);
      final next = [
        if (created.isNotEmpty) created.first else application,
        ..._model.applications,
      ];
      _updateWith(isSubmitting: false, applications: next, clearError: true);
      return true;
    } catch (e) {
      debugPrint('applyleave $e');
      _updateWith(isSubmitting: false);
      return false;
    }
  }

  String _pngFilename(String? name) {
    if (name == null || name.trim().isEmpty) return 'attachment.png';
    final trimmed = name.trim();
    final dot = trimmed.lastIndexOf('.');
    final base = dot > 0 ? trimmed.substring(0, dot) : trimmed;
    return '$base.png';
  }
}
