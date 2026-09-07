import 'dart:typed_data';

import 'package:intl/intl.dart';

class LeaveApplication {
  const LeaveApplication({
    required this.id,
    required this.typeCode,
    required this.typeLabel,
    required this.from,
    required this.to,
    required this.reason,
    this.attachmentName,
    this.attachmentPath,
    this.attachmentBytes,
    this.attachmentUrl,
    this.status = 'Pending',
    this.appliedOn,
    this.reviewedOn,
    this.reviewerRemark,
  });

  final String id;
  final String typeCode;
  final String typeLabel;
  final DateTime from;
  final DateTime to;
  final String reason;
  final String? attachmentName;
  final String? attachmentPath;
  final Uint8List? attachmentBytes;
  final String? attachmentUrl;
  final String status;
  final DateTime? appliedOn;
  final DateTime? reviewedOn;
  final String? reviewerRemark;

  static final _apiDate = DateFormat('yyyy-MM-dd');

  Map<String, dynamic> toRequestBody({
    required String username,
    required String authToken,
    String? hrid,
  }) {
    return {
      'username': username,
      'auth_token': authToken,
      'hrid': hrid ?? '',
      'leave_type': typeCode,
      'from_date': _apiDate.format(from),
      'to_date': _apiDate.format(to),
      'reason': reason,
    };
  }

  static List<LeaveApplication> parseResponse(dynamic response) {
    if (response == null) return const [];
    if (response is LeaveApplication) return [response];

    if (response is List) {
      return [
        for (final item in response)
          if (item is Map) LeaveApplication.fromJson(Map<String, dynamic>.from(item)),
      ];
    }

    if (response is! Map) return const [];
    final map = Map<String, dynamic>.from(response);
    final nested = map['leaves'] ??
        map['leave'] ??
        map['applications'] ??
        map['data'];
    if (nested is List) return parseResponse(nested);
    if (nested is Map) {
      return [LeaveApplication.fromJson(Map<String, dynamic>.from(nested))];
    }
    if (_looksLikeLeave(map)) return [LeaveApplication.fromJson(map)];
    return const [];
  }

  static bool _looksLikeLeave(Map<String, dynamic> json) {
    return json.containsKey('leave_type') ||
        json.containsKey('from_date') ||
        json.containsKey('reason') ||
        json.containsKey('id');
  }

  factory LeaveApplication.fromJson(Map<String, dynamic> json) {
    final typeCode = (json['leave_type'] ?? json['type'] ?? json['type_code'])
            ?.toString() ??
        '';
    return LeaveApplication(
      id: (json['id'] ?? json['leave_id'] ?? '').toString(),
      typeCode: typeCode,
      typeLabel: (json['leave_type_label'] ?? json['type_label'] ?? _labelFor(typeCode))
          .toString(),
      from: _parseDate(json['from_date'] ?? json['from'] ?? json['startdate']),
      to: _parseDate(json['to_date'] ?? json['to'] ?? json['enddate']),
      reason: (json['reason'] ?? json['remarks'] ?? '').toString(),
      attachmentName: _optionalString(
        json['attachment'] ?? json['attachment_name'] ?? json['file'],
      ),
      attachmentUrl: _optionalString(
        json['attachment_url'] ?? json['file_url'] ?? json['image'],
      ),
      status: (json['status'] ?? 'Pending').toString(),
      appliedOn: _tryParseDateTime(json['applied_on'] ?? json['created_at']),
      reviewedOn: _tryParseDateTime(json['reviewed_on']),
      reviewerRemark: _optionalString(json['reviewer_remark'] ?? json['remark']),
    );
  }

  static String _labelFor(String code) {
    switch (code.toUpperCase()) {
      case 'CL':
        return 'Casual Leave (CL)';
      case 'SL':
        return 'Short Leave (SL)';
      case 'SICK':
        return 'Sick Leave (Sick)';
      case 'SIL':
        return 'Special / SIL (SIL)';
      default:
        return code;
    }
  }

  static String? _optionalString(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.toLowerCase() == 'null') return null;
    return text;
  }

  static DateTime _parseDate(dynamic value) {
    return _tryParseDateTime(value) ?? DateTime.now();
  }

  static DateTime? _tryParseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text.replaceFirst(' ', 'T'));
  }
}
