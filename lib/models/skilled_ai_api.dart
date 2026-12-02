import '../service/api_result.dart';
import 'skilled_ai.dart';

const skilledAiCurriculum =
    'Curriculum: Bangladeshi curriculum (NCTB / Bangladesh national curriculum).';

const _align =
    'Align content, learning outcomes, language level, and assessment style with the Bangladeshi curriculum for this grade and subject.';

const _saveDocx =
    'Create one complete educational document for this grade and subject, and save it as a .docx file.';

const _answer =
    'Answer clearly for classroom use. Prefer NCTB textbook content when available.';

String buildSkilledAiDocumentPrompt({
  required SkilledAiActivity activity,
  required String grade,
  required String subject,
  required String topic,
}) {
  final lines = <String>[
    activity.prompt,
    skilledAiCurriculum,
    'Grade: $grade',
    'Subject: $subject',
  ];
  final focus = topic.trim();
  if (focus.isNotEmpty) {
    lines.add('Topic / focus: $focus');
  }
  lines.add('');
  lines.add(_align);
  lines.add(_saveDocx);
  return lines.join('\n');
}

List<Map<String, String>> skilledAiConversationHistory(List<AiChatMessage> messages) {
  final turns = <Map<String, String>>[];
  for (final message in messages) {
    if (message.isError) continue;
    final text = message.text.trim();
    if (text.isEmpty) continue;
    var content = text.length <= 2000 ? text : text.substring(0, 2000);
    final documentName = message.documentName?.trim() ?? '';
    if (!message.fromTeacher && documentName.isNotEmpty) {
      final note = 'Document: $documentName';
      if (!content.contains(note)) content = '$content\n$note';
    }
    turns.add({
      'role': message.fromTeacher ? 'user' : 'assistant',
      'content': content,
    });
  }
  if (turns.length <= 8) return turns;
  return turns.sublist(turns.length - 8);
}

String buildSkilledAiChatPrompt({
  required String grade,
  required String subject,
  required String question,
}) {
  return [
    SkilledAiActivity.chat.prompt,
    skilledAiCurriculum,
    'Grade: $grade',
    'Subject: $subject',
    'Topic / focus: $question',
    '',
    'Teacher question: $question',
    _answer,
  ].join('\n');
}

class SkilledAiReply {
  const SkilledAiReply({
    required this.success,
    required this.text,
    required this.statusCode,
    this.citations = const [],
    this.documentId,
    this.documentName,
    this.canRetry = false,
  });

  final bool success;
  final String text;
  final int statusCode;
  final List<AiCitation> citations;
  final String? documentId;
  final String? documentName;
  final bool canRetry;

  factory SkilledAiReply.fromResult(ApiCallResult result) {
    if (result.transportFailure || result.statusCode < 200 || result.statusCode >= 300) {
      return SkilledAiReply(
        success: false,
        text: result.error ?? ApiCallResult.statusMessage(result.statusCode),
        statusCode: result.statusCode,
        canRetry: true,
      );
    }

    final body = result.body;
    if (body == null) {
      return SkilledAiReply(
        success: false,
        text: 'Skilled AI returned an empty response.',
        statusCode: result.statusCode,
        canRetry: true,
      );
    }

    if (body['success'] != true) {
      final error = body['error'];
      final message = error is String && error.trim().isNotEmpty
          ? error.trim()
          : 'AI service temporarily unavailable.';
      return SkilledAiReply(
        success: false,
        text: message,
        statusCode: result.statusCode,
        canRetry: true,
      );
    }

    final reply = body['reply'];
    if (reply is! String || reply.trim().isEmpty) {
      return SkilledAiReply(
        success: false,
        text: 'Skilled AI returned an empty response.',
        statusCode: result.statusCode,
        canRetry: true,
      );
    }

    final notice = body['file_notice'];
    final text = notice is String && notice.trim().isNotEmpty
        ? '${reply.trim()}\n\n${notice.trim()}'
        : reply.trim();
    final file = _file(body['file']);

    return SkilledAiReply(
      success: true,
      text: text,
      statusCode: result.statusCode,
      citations: _citations(body['citations']),
      documentId: file.$1,
      documentName: file.$2,
    );
  }

  static List<AiCitation> _citations(Object? raw) {
    if (raw is! List) return const [];
    final citations = <AiCitation>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final source = item['source'];
      if (source is! String || source.trim().isEmpty) continue;
      final page = item['page'];
      String? pageText;
      if (page != null) {
        final text = page.toString().trim();
        if (text.isNotEmpty && text != 'null') pageText = text;
      }
      citations.add(AiCitation(source: source.trim(), page: pageText));
    }
    return citations;
  }

  static (String?, String?) _file(Object? raw) {
    if (raw is! Map) return (null, null);
    final id = raw['id']?.toString().trim();
    final filename = raw['filename'];
    return (
      id == null || id.isEmpty ? null : id,
      filename is String && filename.trim().isNotEmpty ? filename.trim() : null,
    );
  }
}
