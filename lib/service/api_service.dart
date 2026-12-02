import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../auth_service/auth_service.dart';
import '../configuration/configuration.dart';
import '../screens/login_page.dart';
import '../models/skilled_ai_document.dart';
import '../utils/common_methods.dart';
import '../utils/constants/colors.dart';
import 'api_download.dart';
import 'api_result.dart';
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
  Future<ApiCallResult> postJson(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    Map<String, String>? extraHeaders,
  }) async {
    final header = await headers();
    header['X-Requested-With'] = 'XMLHttpRequest';
    if (extraHeaders != null) header.addAll(extraHeaders);
    final root = baseUrl ?? this.baseUrl;
    final url = Uri.parse('$root$endPoint');
    _debugApi('POST $url body ${_redactedBody(body)}');
    final client = http.Client();
    try {
      final response = await client
          .post(
            url,
            headers: header,
            body: jsonEncode(body ?? const <String, dynamic>{}),
          )
          .timeout(timeout);
      _debugApi('POST $url status ${response.statusCode}');
      _debugApi(response.body);
      return ApiCallResult.fromHttp(response.statusCode, response.body);
    } on TimeoutException {
      _debugApi('POST $url timed out');
      return ApiCallResult.timeout();
    } catch (error) {
      _debugApi('POST $url failed $error');
      return ApiCallResult.network();
    } finally {
      client.close();
    }
  }

  @override
  Future<ApiDownloadResult> downloadBytes(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    void Function(int received, int? total)? onProgress,
  }) async {
    final header = await headers();
    header['X-Requested-With'] = 'XMLHttpRequest';
    final root = baseUrl ?? this.baseUrl;
    final url = Uri.parse('$root$endPoint');
    _debugApi('POST $url download body ${_redactedBody(body)}');
    final client = http.Client();
    try {
      final request = http.Request('POST', url);
      request.headers.addAll(header);
      request.body = jsonEncode(body ?? const <String, dynamic>{});
      final streamed = await client.send(request).timeout(timeout);
      final builder = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in streamed.stream.timeout(timeout)) {
        builder.add(chunk);
        received += chunk.length;
        onProgress?.call(received, streamed.contentLength);
      }
      final bytes = builder.takeBytes();
      final contentType = streamed.headers['content-type'];
      final filename = filenameFromContentDisposition(
        streamed.headers['content-disposition'],
      );
      _debugApi(
        'POST $url download status ${streamed.statusCode} '
        'bytes ${bytes.length} type ${contentType ?? ''}',
      );
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        return ApiDownloadResult(
          statusCode: streamed.statusCode,
          bytes: bytes,
          filename: filename,
          contentType: contentType,
          error: _downloadError(streamed.statusCode, bytes),
        );
      }
      return ApiDownloadResult(
        statusCode: streamed.statusCode,
        bytes: bytes,
        filename: filename,
        contentType: contentType,
      );
    } on TimeoutException {
      _debugApi('POST $url download timed out');
      return ApiDownloadResult.timeout();
    } catch (error) {
      _debugApi('POST $url download failed $error');
      return ApiDownloadResult.network();
    } finally {
      client.close();
    }
  }

  void _debugApi(String message) {
    if (kDebugMode) debugPrint(message, wrapWidth: 800);
  }

  Map<String, dynamic> _redactedBody(Map<String, dynamic>? body) {
    final copy = Map<String, dynamic>.from(body ?? const {});
    final token = copy['auth_token'];
    if (token is String) {
      copy['auth_token'] = token.isEmpty ? '' : '[redacted ${token.length}]';
    }
    return copy;
  }

  String _downloadError(int statusCode, Uint8List bytes) {
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is String && error.trim().isNotEmpty) return error.trim();
      }
    } catch (_) {}
    switch (statusCode) {
      case 401:
        return 'Please sign in.';
      case 403:
        return 'Request origin is not allowed.';
      case 404:
        return 'The generated file is no longer available.';
      case 500:
        return 'AI service temporarily unavailable.';
      default:
        return 'The document could not be downloaded.';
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
