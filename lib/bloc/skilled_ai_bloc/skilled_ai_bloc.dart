import 'dart:async';

import '../../auth_service/auth_service.dart';
import '../../configuration/configuration.dart';
import '../../models/skilled_ai.dart';
import '../../models/skilled_ai_api.dart';
import '../../models/skilled_ai_document.dart';
import '../../service/base_service.dart';
import '../../utils/constants/app_strings.dart';
import 'skilled_ai_bloc_model.dart';
import 'skilled_ai_files.dart';

class _PendingAiRequest {
  const _PendingAiRequest({
    required this.message,
    required this.generate,
    required this.activity,
    required this.history,
  });

  final String message;
  final bool generate;
  final String activity;
  final List<Map<String, String>> history;
}

class SkilledAiBloc {
  SkilledAiBloc({required this.service, SkilledAiFiles? files})
      : files = files ?? DeviceSkilledAiFiles();

  final BaseService service;
  final SkilledAiFiles files;

  final StreamController<SkilledAiBlocModel> _modelController =
      StreamController<SkilledAiBlocModel>.broadcast();

  Stream<SkilledAiBlocModel> get modelStream => _modelController.stream;
  SkilledAiBlocModel _model = SkilledAiBlocModel();
  SkilledAiBlocModel get current => _model;
  int _requestId = 0;
  int _epoch = 0;
  _PendingAiRequest? _pending;

  static const chatTimeout = Duration(seconds: 130);
  static const documentTimeout = Duration(seconds: 185);

  void dispose() {
    _requestId++;
    _modelController.close();
  }

  void selectGrade(String grade) => _updateWith(grade: grade);

  void selectSubject(String subject) => _updateWith(subject: subject);

  void selectActivity(SkilledAiActivity activity) =>
      _updateWith(activity: activity);

  void updateDraft(String draft) => _updateWith(draft: draft);

  Future<bool> startConversation() async {
    if (!_model.canStart) return false;
    final grade = _model.grade!;
    final subject = _model.subject!;
    final activity = _model.activity!;
    final topic = _model.draft.trim();
    final generate = activity.createsDocument;
    final requestId = ++_requestId;
    _pending = _PendingAiRequest(
      message: generate
          ? buildSkilledAiDocumentPrompt(
              activity: activity,
              grade: grade,
              subject: subject,
              topic: topic,
            )
          : buildSkilledAiChatPrompt(
              grade: grade,
              subject: subject,
              question: topic,
            ),
      generate: generate,
      activity: activity.requestKey,
      history: const [],
    );
    _updateWith(
      draft: '',
      isReplying: true,
      awaitingDocument: generate,
      messages: [
        AiChatMessage(
          id: _nextId(),
          text: topic,
          fromTeacher: true,
          sentAt: DateTime.now(),
        ),
      ],
    );
    unawaited(_dispatch(requestId));
    return true;
  }

  Future<void> send(String text) async {
    final question = text.trim();
    final grade = _model.grade ?? '';
    final subject = _model.subject ?? '';
    if (question.isEmpty || _model.isReplying || grade.isEmpty || subject.isEmpty) {
      return;
    }
    final requestId = ++_requestId;
    final history = skilledAiConversationHistory(_model.messages);
    _pending = _PendingAiRequest(
      message: buildSkilledAiChatPrompt(
        grade: grade,
        subject: subject,
        question: question,
      ),
      generate: false,
      activity: SkilledAiActivity.chat.requestKey,
      history: history,
    );
    _updateWith(
      isReplying: true,
      awaitingDocument: false,
      messages: [
        ..._seal(_model.messages),
        AiChatMessage(
          id: _nextId(),
          text: question,
          fromTeacher: true,
          sentAt: DateTime.now(),
        ),
      ],
    );
    unawaited(_dispatch(requestId));
  }

  Future<void> retry() async {
    if (_pending == null || _model.isReplying) return;
    final requestId = ++_requestId;
    final messages = [..._model.messages];
    if (messages.isNotEmpty && messages.last.isError) {
      messages.removeLast();
    }
    _updateWith(
      isReplying: true,
      awaitingDocument: _pending!.generate,
      messages: messages,
    );
    unawaited(_dispatch(requestId));
  }

  void newChat() {
    _requestId++;
    _epoch++;
    _pending = null;
    _model = SkilledAiBlocModel();
    if (!_modelController.isClosed) _modelController.add(_model);
  }

  void reset() {
    _requestId++;
    _epoch++;
    _pending = null;
    _model = SkilledAiBlocModel();
    if (!_modelController.isClosed) _modelController.add(_model);
  }

  Future<void> _dispatch(int requestId) async {
    final pending = _pending;
    if (pending == null) return;
    final credentials = await _credentials();
    if (_stale(requestId)) return;
    if (credentials == null) {
      _fail(requestId, 'Please sign in.');
      return;
    }

    final body = <String, dynamic>{
      'message': pending.message,
      'generate': pending.generate,
      'activity': pending.activity,
      'username': credentials['username'],
      'auth_token': credentials['auth_token'],
      'shift': credentials['shift'],
    };
    if (pending.history.isNotEmpty) {
      body['history'] = pending.history;
    }
    final result = await service.postJson(
      aiChat,
      baseUrl: AppConfig.aiBaseUrl,
      timeout: pending.generate ? documentTimeout : chatTimeout,
      body: body,
    );
    if (_stale(requestId)) return;

    final reply = SkilledAiReply.fromResult(result);
    if (!reply.success) {
      _fail(requestId, reply.text);
      return;
    }

    _pending = null;
    _updateWith(
      isReplying: false,
      awaitingDocument: false,
      messages: [
        ..._model.messages,
        AiChatMessage(
          id: _nextId(),
          text: reply.text,
          fromTeacher: false,
          sentAt: DateTime.now(),
          citations: reply.citations,
          documentName: reply.documentName ??
              (reply.documentId == null ? null : 'Word document'),
          documentId: reply.documentId,
        ),
      ],
    );
  }

  void _fail(int requestId, String text) {
    if (_stale(requestId)) return;
    _updateWith(
      isReplying: false,
      awaitingDocument: false,
      messages: [
        ..._model.messages,
        AiChatMessage(
          id: _nextId(),
          text: text,
          fromTeacher: false,
          sentAt: DateTime.now(),
          isError: true,
          canRetry: true,
        ),
      ],
    );
  }

  Future<Map<String, String>?> _credentials() async {
    final session = await teacherApiBody();
    final username = '${session['username'] ?? ''}'.trim();
    final token = '${session['auth_token'] ?? ''}'.trim();
    var shift = '${session['shift'] ?? '1'}'.trim();
    if (!RegExp(r'^[0-9]{1,2}$').hasMatch(shift)) shift = '1';
    if (username.isEmpty || token.isEmpty) return null;
    if (username.contains('\n') ||
        username.contains('\r') ||
        username.contains('\u0000') ||
        token.length > 512) {
      return null;
    }
    return {
      'username': username,
      'auth_token': token,
      'shift': shift,
    };
  }

  bool _stale(int requestId) =>
      _modelController.isClosed || requestId != _requestId;

  String _downloadKey(AiChatMessage message) {
    final id = message.documentId?.trim() ?? '';
    if (skilledAiDocumentIdOk(id)) return id;
    return 'missing:${message.id}';
  }

  Future<AiDownloadOutcome?> downloadDocument(String messageId) async {
    final message = _messageById(messageId);
    if (message == null) {
      return const AiDownloadOutcome(
        ok: false,
        message: 'The document could not be downloaded.',
      );
    }
    final key = _downloadKey(message);
    if (_model.downloads[key]?.inProgress == true) return null;
    final id = message.documentId?.trim() ?? '';
    if (!skilledAiDocumentIdOk(id)) {
      const outcome = AiDownloadOutcome(
        ok: false,
        message: 'This document has no file to download.',
      );
      _setDownload(key, AiDocumentDownload(error: outcome.message));
      return outcome;
    }

    final epoch = _epoch;
    _setDownload(key, const AiDocumentDownload(inProgress: true, progress: 0));
    final credentials = await _credentials();
    if (epoch != _epoch || _modelController.isClosed) return null;
    if (credentials == null) {
      const outcome = AiDownloadOutcome(ok: false, message: 'Please sign in.');
      _setDownload(key, AiDocumentDownload(error: outcome.message));
      return outcome;
    }

    final result = await service.downloadBytes(
      aiDocument,
      baseUrl: AppConfig.aiBaseUrl,
      timeout: const Duration(seconds: 60),
      body: {
        'id': id,
        'username': credentials['username'],
        'auth_token': credentials['auth_token'],
        'shift': credentials['shift'],
      },
      onProgress: (received, total) {
        if (epoch != _epoch || _modelController.isClosed) return;
        final progress = total == null || total <= 0
            ? null
            : (received / total).clamp(0, 1).toDouble();
        _setDownload(
          key,
          AiDocumentDownload(inProgress: true, progress: progress),
        );
      },
    );
    if (epoch != _epoch || _modelController.isClosed) return null;

    final failure = skilledAiDownloadFailure(result);
    if (failure != null) {
      _setDownload(key, AiDocumentDownload(error: failure));
      return AiDownloadOutcome(ok: false, message: failure);
    }

    final filename = skilledAiDownloadName(
      result.filename ?? message.documentName,
    );
    try {
      final path = await files.saveDocx(result.bytes!, filename);
      if (epoch != _epoch || _modelController.isClosed) return null;
      _setDownload(
        key,
        AiDocumentDownload(savedPath: path, progress: 1),
      );
      return AiDownloadOutcome(ok: true, message: 'Saved $filename');
    } catch (_) {
      const outcome = AiDownloadOutcome(
        ok: false,
        message: 'The document could not be saved.',
      );
      _setDownload(key, AiDocumentDownload(error: outcome.message));
      return outcome;
    }
  }

  Future<AiDownloadOutcome?> shareDocument(String messageId) async {
    final message = _messageById(messageId);
    if (message == null) return null;
    final saved = _model.downloads[_downloadKey(message)];
    final path = saved?.savedPath;
    if (path == null || path.isEmpty) {
      return const AiDownloadOutcome(
        ok: false,
        message: 'Download the document before opening it.',
      );
    }
    final filename = skilledAiDownloadName(message.documentName);
    try {
      await files.shareDocx(path, filename);
      return AiDownloadOutcome(ok: true, message: 'Ready to open $filename');
    } catch (_) {
      return const AiDownloadOutcome(
        ok: false,
        message: 'The document could not be opened.',
      );
    }
  }

  AiChatMessage? _messageById(String id) {
    for (final message in _model.messages) {
      if (message.id == id) return message;
    }
    return null;
  }

  void _setDownload(String key, AiDocumentDownload status) {
    _model = _model.copyWith(downloads: {..._model.downloads, key: status});
    if (!_modelController.isClosed) _modelController.add(_model);
  }

  List<AiChatMessage> _seal(List<AiChatMessage> messages) {
    return [
      for (final message in messages)
        if (message.canRetry) message.copyWith(canRetry: false) else message,
    ];
  }

  void _updateWith({
    String? grade,
    String? subject,
    SkilledAiActivity? activity,
    String? draft,
    List<AiChatMessage>? messages,
    bool? isReplying,
    bool? awaitingDocument,
  }) {
    _model = _model.copyWith(
      grade: grade,
      subject: subject,
      activity: activity,
      draft: draft,
      messages: messages,
      isReplying: isReplying,
      awaitingDocument: awaitingDocument,
    );
    if (!_modelController.isClosed) _modelController.add(_model);
  }

  String _nextId() => DateTime.now().microsecondsSinceEpoch.toString();
}
