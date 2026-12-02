import 'dart:typed_data';

import '../service/api_download.dart';

const skilledAiDocxMime =
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

bool skilledAiDocumentIdOk(String? id) {
  final value = id?.trim() ?? '';
  return RegExp(r'^[a-f0-9]{32}$').hasMatch(value);
}

String skilledAiDownloadName(String? suggested) {
  var name = (suggested ?? '').trim();
  final split = name.split(RegExp(r'[\\/]'));
  name = split.isEmpty ? '' : split.last;
  name = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  name = name.replaceAll(RegExp(r'^\.+'), '');
  if (name.isEmpty) name = 'document.docx';
  if (!name.toLowerCase().endsWith('.docx')) name = '$name.docx';
  if (name.length > 80) name = name.substring(name.length - 80);
  if (!name.toLowerCase().endsWith('.docx')) name = 'document.docx';
  return name;
}

bool skilledAiDocxBytes(Uint8List? bytes) {
  if (bytes == null || bytes.length < 4) return false;
  return bytes[0] == 0x50 &&
      bytes[1] == 0x4B &&
      (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07);
}

String? skilledAiDownloadFailure(ApiDownloadResult result) {
  if (result.timedOut) return 'The request timed out. Please try again.';
  if (result.networkError) {
    return 'The network request failed. Please try again.';
  }
  if (result.statusCode == 401) return result.error ?? 'Please sign in.';
  if (result.statusCode == 403) {
    return result.error ?? 'Request origin is not allowed.';
  }
  if (result.statusCode == 404) {
    return result.error ?? 'The generated file is no longer available.';
  }
  if (result.statusCode == 500) {
    return result.error ?? 'AI service temporarily unavailable.';
  }
  if (result.statusCode < 200 || result.statusCode >= 300) {
    return result.error ?? 'The document could not be downloaded.';
  }
  final type = (result.contentType ?? '').toLowerCase();
  if (type.contains('json') || !skilledAiDocxBytes(result.bytes)) {
    return 'The document could not be downloaded.';
  }
  return null;
}

String? filenameFromContentDisposition(String? header) {
  if (header == null || header.trim().isEmpty) return null;
  final quoted = RegExp(
    'filename="([^"]+)"',
    caseSensitive: false,
  ).firstMatch(header);
  if (quoted != null) return quoted.group(1);
  final plain = RegExp(
    r'filename=([^;]+)',
    caseSensitive: false,
  ).firstMatch(header);
  return plain?.group(1)?.trim();
}
