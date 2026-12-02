import 'package:flutter/material.dart';

import '../utils/common_methods.dart';
import 'api_download.dart';
import 'api_result.dart';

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

  Future<ApiCallResult> postJson(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    Map<String, String>? extraHeaders,
  });

  Future<ApiDownloadResult> downloadBytes(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    void Function(int received, int? total)? onProgress,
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
