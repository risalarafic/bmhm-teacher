import '../../models/skilled_ai.dart';

class SkilledAiBlocModel {
  SkilledAiBlocModel({
    this.grade,
    this.subject,
    this.activity,
    this.draft = '',
    this.messages = const [],
    this.isReplying = false,
    this.awaitingDocument = false,
    this.downloads = const {},
  });

  final String? grade;
  final String? subject;
  final SkilledAiActivity? activity;
  final String draft;
  final List<AiChatMessage> messages;
  final bool isReplying;
  final bool awaitingDocument;
  final Map<String, AiDocumentDownload> downloads;

  bool get hasSelection =>
      grade != null && subject != null && activity != null;

  bool get canStart =>
      hasSelection && draft.trim().isNotEmpty && !isReplying;

  String get contextLabel {
    final parts = <String>[
      ?grade,
      ?subject,
      ?activity?.label,
    ];
    return parts.join('  ·  ');
  }

  SkilledAiBlocModel copyWith({
    String? grade,
    String? subject,
    SkilledAiActivity? activity,
    String? draft,
    List<AiChatMessage>? messages,
    bool? isReplying,
    bool? awaitingDocument,
    Map<String, AiDocumentDownload>? downloads,
    bool clearGrade = false,
    bool clearSubject = false,
    bool clearActivity = false,
  }) {
    return SkilledAiBlocModel(
      grade: clearGrade ? null : (grade ?? this.grade),
      subject: clearSubject ? null : (subject ?? this.subject),
      activity: clearActivity ? null : (activity ?? this.activity),
      draft: draft ?? this.draft,
      messages: messages ?? this.messages,
      isReplying: isReplying ?? this.isReplying,
      awaitingDocument: awaitingDocument ?? this.awaitingDocument,
      downloads: downloads ?? this.downloads,
    );
  }
}
