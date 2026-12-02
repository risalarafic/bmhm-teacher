import 'dart:convert';

class ApiCallResult {
  const ApiCallResult({
    required this.statusCode,
    this.body,
    this.error,
    this.timedOut = false,
    this.networkError = false,
  });

  final int statusCode;
  final Map<String, dynamic>? body;
  final String? error;
  final bool timedOut;
  final bool networkError;

  bool get transportFailure => timedOut || networkError;

  factory ApiCallResult.timeout() {
    return const ApiCallResult(
      statusCode: 0,
      timedOut: true,
      error: 'The request timed out. Please try again.',
    );
  }

  factory ApiCallResult.network() {
    return const ApiCallResult(
      statusCode: 0,
      networkError: true,
      error: 'The network request failed. Please try again.',
    );
  }

  factory ApiCallResult.fromHttp(int statusCode, String raw) {
    final json = _decodeMap(raw);
    if (statusCode >= 200 && statusCode < 300) {
      return ApiCallResult(statusCode: statusCode, body: json);
    }
    return ApiCallResult(
      statusCode: statusCode,
      body: json,
      error: _string(json?['error']) ?? statusMessage(statusCode),
    );
  }

  static String statusMessage(int statusCode) {
    switch (statusCode) {
      case 401:
        return 'Please sign in.';
      case 403:
        return 'Request origin is not allowed.';
      case 429:
        return 'Too many AI requests. Please wait a few minutes.';
      default:
        return 'AI service temporarily unavailable.';
    }
  }

  static Map<String, dynamic>? _decodeMap(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  static String? _string(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    if (text.isEmpty) return null;
    return text;
  }
}
