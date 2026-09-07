import 'package:flutter/material.dart';

import '../utils/common_methods.dart';

abstract class BaseService {
  Future<dynamic> execute(
    BuildContext context,
    String endPoint, {
    Method method = Method.get,
    Map<String, dynamic>? body,
    bool showLoading = true,
    bool isSetting = false,
    bool showSnackBar = true,
  });

  Future<dynamic> executeMultiPart(
    BuildContext context,
    String endPoint, {
    Map<String, String>? body,
    String? filePath,
    String fileField = 'attachment',
    bool showLoading = true,
    bool showSnackBar = true,
  });

  Future<dynamic> executeDioMultipart(
    BuildContext context,
    String endPoint, {
    required Map<String, dynamic> fields,
    List<int>? fileBytes,
    String fileField = 'file',
    String filename = 'upload.jpg',
    bool showLoading = true,
    bool showSnackBar = true,
  });
}
