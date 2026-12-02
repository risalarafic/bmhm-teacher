import 'dart:typed_data';

class ApiDownloadResult {
  const ApiDownloadResult({
    required this.statusCode,
    this.bytes,
    this.filename,
    this.contentType,
    this.error,
    this.timedOut = false,
    this.networkError = false,
  });

  final int statusCode;
  final Uint8List? bytes;
  final String? filename;
  final String? contentType;
  final String? error;
  final bool timedOut;
  final bool networkError;

  factory ApiDownloadResult.timeout() {
    return const ApiDownloadResult(
      statusCode: 0,
      timedOut: true,
      error: 'The request timed out. Please try again.',
    );
  }

  factory ApiDownloadResult.network() {
    return const ApiDownloadResult(
      statusCode: 0,
      networkError: true,
      error: 'The network request failed. Please try again.',
    );
  }
}
