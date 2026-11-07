import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../auth_service/auth_service.dart';
import '../configuration/configuration.dart';
import '../screens/login_page.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import 'base_service.dart';

class APIService implements BaseService {
  String get baseUrl => AppConfig.baseUrl;

  Future<Map<String, String>> headers() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final header = <String, String>{
      'Accept': 'application/json',
      'Accept-Language': 'en',
      'Content-Type': 'application/json',
      'AppToken': 'Bearer ${AppConfig.appToken}',
      'DeviceType': deviceType,
      'AppVersion': packageInfo.version,
      'Connection': 'keep-alive',
    };
    final userToken = teacher?.token ?? kToken;
    if (userToken != null && userToken.isNotEmpty) {
      header['Authorization'] = 'Bearer $userToken';
    }
    return header;
  }

  @override
  Future<dynamic> execute(
    BuildContext context,
    String endPoint, {
    Method method = Method.get,
    Map<String, dynamic>? body,
    bool showLoading = true,
    bool isSetting = false,
    bool showSnackBar = true,
  }) async {
    if (showLoading) showLoaderDialog(context);
    final header = await headers();
    final url = Uri.parse('$baseUrl$endPoint');
    debugPrint('url $url body $body method $method');

    try {
      final http.Response response;
      switch (method) {
        case Method.get:
          response = await http.get(url, headers: header);
          break;
        case Method.post:
          response = await http.post(
            url,
            body: jsonEncode(body),
            headers: header,
          );
          break;
        case Method.delete:
          response = await http.delete(
            url,
            body: jsonEncode(body),
            headers: header,
          );
          break;
        case Method.update:
          response = await http.put(
            url,
            body: jsonEncode(body),
            headers: header,
          );
          break;
      }
      debugPrint('response status ${response.statusCode}');
      debugPrint(response.body, wrapWidth: 800);
      if (!context.mounted) return null;
      return _returnResponse(
        response,
        context,
        method,
        showSnackBar,
      );
    } catch (e) {
      debugPrint('error $e');
      if (context.mounted && showSnackBar) {
        showSnackBarMessage(
          e.toString().replaceFirst('Exception: ', ''),
          context,
          AppColors.red,
        );
      }
      return null;
    } finally {
      if (showLoading && context.mounted) hideLoader(context);
    }
  }

  dynamic _returnResponse(
    http.Response response,
    BuildContext context,
    Method method,
    bool showSnackBar,
  ) {
    switch (response.statusCode) {
      case 200:
      case 201:
        return _responseBody(response.body, context, method, showSnackBar);
      case 401:
        clearPrefs();
        if (context.mounted) {
          openAsNewPage(context, LoginPage.create(context));
        }
        return null;
      default:
        _handleError(response.body, context, showSnackBar, response.statusCode);
        return null;
    }
  }

  dynamic _responseBody(
    String body,
    BuildContext context,
    Method method,
    bool showSnackBar,
  ) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return trimmed;

    dynamic responseJson;
    try {
      responseJson = jsonDecode(trimmed);
    } on FormatException {
      // applyleave.php returns a PHP dump, not JSON:
      // string(50) "uploads/....png"
      return trimmed;
    }
    if (responseJson is! Map<String, dynamic>) return responseJson;

    final hasError = responseJson['error'] == true ||
        responseJson['success'] == false;
    final message = responseJson['message']?.toString() ?? '';
    final data = responseJson['data'] ?? responseJson;

    if (hasError) {
      if (showSnackBar && context.mounted) {
        showSnackBarMessage(message, context, AppColors.red);
      }
      return null;
    }

    if (showSnackBar && message.isNotEmpty && method != Method.get) {
      showSnackBarMessage(message, context, AppColors.green);
    }
    return data;
  }

  void _handleError(
    String body,
    BuildContext context,
    bool showSnackBar,
    int statusCode,
  ) {
    var message = statusCode == 404
        ? 'Unable to sign in right now. Please try again later.'
        : 'Something went wrong';
    try {
      final responseJson = jsonDecode(body);
      if (responseJson is Map && responseJson['message'] != null) {
        message = responseJson['message'].toString();
      }
    } catch (_) {}
    if (showSnackBar && context.mounted) {
      showSnackBarMessage(message, context, AppColors.red);
    }
  }

  @override
  Future<dynamic> executeMultiPart(
    BuildContext context,
    String endPoint, {
    Map<String, String>? body,
    String? filePath,
    String fileField = 'attachment',
    bool showLoading = true,
    bool showSnackBar = true,
  }) async {
    if (showLoading) showLoaderDialog(context);
    final header = await headers();
    header.remove('Content-Type');
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl$endPoint'),
    );
    request.headers.addAll(header);
    if (body != null) request.fields.addAll(body);
    if (filePath != null && filePath.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath(fileField, filePath),
      );
    }
    debugPrint('url ${request.url} multipart $body file $filePath');

    try {
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      debugPrint('response status ${response.statusCode}');
      debugPrint(response.body, wrapWidth: 800);
      if (!context.mounted) return null;
      return _returnResponse(
        response,
        context,
        Method.post,
        showSnackBar,
      );
    } catch (e) {
      debugPrint('ERROR $e');
      if (context.mounted && showSnackBar) {
        showSnackBarMessage(
          e.toString().replaceFirst('Exception: ', ''),
          context,
          AppColors.red,
        );
      }
      return null;
    } finally {
      if (showLoading && context.mounted) hideLoader(context);
    }
  }

  @override
  Future<dynamic> executeDioMultipart(
    BuildContext context,
    String endPoint, {
    required Map<String, dynamic> fields,
    List<int>? fileBytes,
    String fileField = 'file',
    String filename = 'upload.jpg',
    bool showLoading = true,
    bool showSnackBar = true,
  }) async {
    if (showLoading) showLoaderDialog(context);
    final header = await headers();
    header.remove('Content-Type');

    final payload = Map<String, dynamic>.from(fields);
    if (fileBytes != null && fileBytes.isNotEmpty) {
      payload[fileField] = MultipartFile.fromBytes(
        Uint8List.fromList(fileBytes),
        filename: filename,
        contentType: MediaType('image', 'png'),
      );
    }
    final formData = FormData.fromMap(payload);
    debugPrint(
      'url $baseUrl$endPoint dio multipart $fields $fileField=$filename bytes=${fileBytes?.length ?? 0}',
    );

    try {
      final dio = Dio();
      final response = await dio.post<dynamic>(
        '$baseUrl$endPoint',
        data: formData,
        options: Options(
          headers: header,
          responseType: ResponseType.plain,
          validateStatus: (status) => status != null && status < 600,
        ),
      );
      final raw = response.data is String
          ? response.data as String
          : jsonEncode(response.data);
      debugPrint('response status ${response.statusCode}');
      debugPrint(raw, wrapWidth: 800);
      if (!context.mounted) return null;
      return _returnResponse(
        http.Response(raw, response.statusCode ?? 500),
        context,
        Method.post,
        showSnackBar,
      );
    } catch (e) {
      debugPrint('ERROR $e');
      if (context.mounted && showSnackBar) {
        showSnackBarMessage(
          e.toString().replaceFirst('Exception: ', ''),
          context,
          AppColors.red,
        );
      }
      return null;
    } finally {
      if (showLoading && context.mounted) hideLoader(context);
    }
  }
}
