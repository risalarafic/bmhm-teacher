import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bmhm_teacher/bloc/skilled_ai_bloc/skilled_ai_bloc.dart';
import 'package:bmhm_teacher/configuration/configuration.dart';
import 'package:bmhm_teacher/bloc/skilled_ai_bloc/skilled_ai_files.dart';
import 'package:bmhm_teacher/models/skilled_ai.dart';
import 'package:bmhm_teacher/models/skilled_ai_api.dart';
import 'package:bmhm_teacher/models/skilled_ai_document.dart';
import 'package:bmhm_teacher/models/user.dart';
import 'package:bmhm_teacher/provider/theme_provider.dart';
import 'package:bmhm_teacher/screens/skilled_ai_page.dart';
import 'package:bmhm_teacher/service/api_download.dart';
import 'package:bmhm_teacher/service/api_result.dart';
import 'package:bmhm_teacher/service/base_service.dart';
import 'package:bmhm_teacher/utils/common_methods.dart';
import 'package:bmhm_teacher/utils/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    teacher = Teacher(
      email: 'teacher.a@bmhm.test',
      token: 'token-a',
      shift: 1,
      hrid: 99999,
    );
    kToken = 'token-a';
  });

  tearDown(() {
    teacher = null;
    kToken = null;
  });

  test('document and chat prompts match the web client', () {
    expect(
      buildSkilledAiDocumentPrompt(
        activity: SkilledAiActivity.lessonPlan,
        grade: 'Grade 8',
        subject: 'Physics',
        topic: "Ohm's law",
      ),
      "Create a downloadable Microsoft Word lesson plan document using these details:\n"
      '\n'
      'Curriculum: Bangladeshi curriculum (NCTB / Bangladesh national curriculum).\n'
      'Grade: Grade 8\n'
      'Subject: Physics\n'
      "Topic / focus: Ohm's law\n"
      '\n'
      'Align content, learning outcomes, language level, and assessment style with the Bangladeshi curriculum for this grade and subject.\n'
      'Create one complete educational document for this grade and subject, and save it as a .docx file.',
    );
    expect(
      buildSkilledAiDocumentPrompt(
        activity: SkilledAiActivity.worksheet,
        grade: 'Grade 5',
        subject: 'Mathematics',
        topic: 'Fractions',
      ),
      startsWith(
        'Create a downloadable Microsoft Word worksheet document using these details:\n',
      ),
    );
    expect(
      buildSkilledAiDocumentPrompt(
        activity: SkilledAiActivity.quiz,
        grade: 'Grade 6',
        subject: 'Biology',
        topic: 'Cells',
      ),
      startsWith(
        'Create a downloadable Microsoft Word quiz document using these details:\n',
      ),
    );
    expect(
      buildSkilledAiChatPrompt(
        grade: 'KG I',
        subject: 'English',
        question: 'What is a noun?',
      ),
      "Answer the teacher's question clearly for classroom use.\n"
      '\n'
      'Curriculum: Bangladeshi curriculum (NCTB / Bangladesh national curriculum).\n'
      'Grade: KG I\n'
      'Subject: English\n'
      'Topic / focus: What is a noun?\n'
      '\n'
      'Teacher question: What is a noun?\n'
      'Answer clearly for classroom use. Prefer NCTB textbook content when available.',
    );
  });

  test('parser keeps reply, citations, document id, and failures', () {
    final success = SkilledAiReply.fromResult(
      ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "A noun names a person, place, or thing.",
  "citations": [{"source": "English — KG I", "page": 4, "score": 0.8}],
  "file": {"id": "abc123", "filename": "KG_I_English_Quiz.docx"}
}
'''),
    );
    expect(success.success, isTrue);
    expect(success.text, 'A noun names a person, place, or thing.');
    expect(success.citations.single.label, 'English — KG I, p. 4');
    expect(success.documentId, 'abc123');
    expect(success.documentName, 'KG_I_English_Quiz.docx');

    final empty = SkilledAiReply.fromResult(
      ApiCallResult.fromHttp(200, '{"success":true,"reply":"  "}'),
    );
    expect(empty.success, isFalse);
    expect(empty.text, 'Skilled AI returned an empty response.');
    expect(empty.canRetry, isTrue);

    expect(
      ApiCallResult.fromHttp(401, '{"success":false,"error":"Please sign in."}').error,
      'Please sign in.',
    );
    expect(
      ApiCallResult.fromHttp(403, '{"success":false,"error":"Request origin is not allowed."}').error,
      'Request origin is not allowed.',
    );
    expect(
      ApiCallResult.fromHttp(
        429,
        '{"success":false,"error":"Too many AI requests. Please wait a few minutes."}',
      ).error,
      'Too many AI requests. Please wait a few minutes.',
    );
    expect(
      ApiCallResult.fromHttp(500, '<html>error</html>').error,
      'AI service temporarily unavailable.',
    );
    expect(ApiCallResult.timeout().timedOut, isTrue);
    expect(ApiCallResult.network().networkError, isTrue);
  });

  test('lesson plan, worksheet, and quiz request a document', () async {
    await _expectRequest(
      activity: SkilledAiActivity.lessonPlan,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: "Ohm's law",
      generate: true,
      activityKey: 'lesson_plan',
      promptStart:
          'Create a downloadable Microsoft Word lesson plan document using these details:\n',
    );
    await _expectRequest(
      activity: SkilledAiActivity.worksheet,
      grade: 'Grade 5',
      subject: 'Mathematics',
      topic: 'Fractions',
      generate: true,
      activityKey: 'worksheet',
      promptStart:
          'Create a downloadable Microsoft Word worksheet document using these details:\n',
    );
    await _expectRequest(
      activity: SkilledAiActivity.quiz,
      grade: 'Grade 6',
      subject: 'Biology',
      topic: 'Cells',
      generate: true,
      activityKey: 'quiz',
      promptStart:
          'Create a downloadable Microsoft Word quiz document using these details:\n',
    );
  });

  test('a normal teacher question does not request a document', () async {
    final service = _ScriptedService([_reply('A noun names a person, place, or thing.')]);
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.chat,
      grade: 'KG I',
      subject: 'English',
      topic: 'What is a noun?',
    );
    addTearDown(bloc.dispose);

    expect(await bloc.startConversation(), isTrue);
    await _settled(bloc);

    final body = service.bodies.single;
    expect(service.endpoints.single, aiChat);
    expect(service.baseUrls.single, AppConfig.aiBaseUrl);
    expect(service.timeouts.single, SkilledAiBloc.chatTimeout);
    expect(body['generate'], isFalse);
    expect(body['activity'], 'other');
    expect(body['username'], 'teacher.a@bmhm.test');
    expect(body['auth_token'], 'token-a');
    expect(body['shift'], '1');
    expect(body.containsKey('hrid'), isFalse);
    expect(body['message'], contains('Teacher question: What is a noun?'));
    expect(bloc.current.messages.last.text, contains('A noun names a person, place, or thing.'));
    expect(bloc.current.messages.last.documentId, isNull);
    expect(bloc.current.messages.where((message) => message.fromTeacher), hasLength(1));
  });

  test('invalid authentication stays in the conversation and can be retried', () async {
    final service = _ScriptedService([
      ApiCallResult.fromHttp(401, '{"success":false,"error":"Please sign in."}'),
      _reply('Signed in reply.'),
    ]);
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.chat,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: 'What is force?',
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    await _settled(bloc);

    expect(bloc.current.messages.first.text, 'What is force?');
    expect(bloc.current.messages.last.isError, isTrue);
    expect(bloc.current.messages.last.text, 'Please sign in.');
    expect(bloc.current.messages.last.canRetry, isTrue);
    expect(bloc.current.isReplying, isFalse);

    await bloc.retry();
    await _settled(bloc);

    expect(service.calls, 2);
    expect(bloc.current.messages.where((message) => message.fromTeacher), hasLength(1));
    expect(bloc.current.messages.last.text, 'Signed in reply.');
    expect(bloc.current.messages.last.isError, isFalse);
  });

  test('network failure, timeout, and rate limit keep the question', () async {
    await _expectFailure(
      ApiCallResult.network(),
      'The network request failed. Please try again.',
    );
    await _expectFailure(
      ApiCallResult.timeout(),
      'The request timed out. Please try again.',
    );
    await _expectFailure(
      ApiCallResult.fromHttp(
        429,
        '{"success":false,"error":"Too many AI requests. Please wait a few minutes."}',
      ),
      'Too many AI requests. Please wait a few minutes.',
    );
    await _expectFailure(
      ApiCallResult.fromHttp(500, '{"success":false,"error":"AI service temporarily unavailable."}'),
      'AI service temporarily unavailable.',
    );
  });

  test('an empty reply can be retried without a second question', () async {
    final service = _ScriptedService([
      ApiCallResult.fromHttp(200, '{"success":true,"reply":""}'),
      _reply('Here is the explanation.'),
    ]);
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.chat,
      grade: 'Grade 4',
      subject: 'English',
      topic: 'What is a verb?',
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    await _settled(bloc);
    expect(bloc.current.messages.last.text, 'Skilled AI returned an empty response.');

    await bloc.retry();
    await _settled(bloc);
    expect(bloc.current.messages.where((message) => message.text == 'What is a verb?'), hasLength(1));
    expect(bloc.current.messages.last.text, 'Here is the explanation.');
  });

  test('a follow-up keeps the class context and earlier turns', () async {
    final service = _ScriptedService([
      ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "Lesson answer about Ohm's law.",
  "file": {"id": "file-9", "filename": "Grade_8_Physics_Lesson_Plan.docx"}
}
'''),
      ApiCallResult.fromHttp(500, '{"success":false,"error":"AI service temporarily unavailable."}'),
      _reply('Use a battery and a bulb.'),
    ]);
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.lessonPlan,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: "Ohm's law",
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    await _settled(bloc);
    expect(service.bodies.single.containsKey('history'), isFalse);

    await bloc.send('Give a classroom example');
    await _settled(bloc);

    final failed = service.bodies[1];
    expect(failed['generate'], isFalse);
    expect(failed['message'], contains('Grade: Grade 8'));
    expect(failed['message'], contains('Subject: Physics'));
    expect(failed['message'], contains('Teacher question: Give a classroom example'));
    expect(failed['history'], [
      {'role': 'user', 'content': "Ohm's law"},
      {
        'role': 'assistant',
        'content':
            "Lesson answer about Ohm's law.\nDocument: Grade_8_Physics_Lesson_Plan.docx",
      },
    ]);
    expect(bloc.current.messages.first.text, "Ohm's law");
    expect(bloc.current.messages.last.isError, isTrue);

    await bloc.retry();
    await _settled(bloc);
    expect(service.bodies[2]['history'], failed['history']);
    expect(bloc.current.messages.where((message) => message.fromTeacher), hasLength(2));
    expect(bloc.current.messages.last.text, 'Use a battery and a bulb.');
  });

  test('new chat drops the previous conversation', () async {
    final gate = Completer<void>();
    final service = _ScriptedService(
      [_reply('Late lesson.'), _reply('Speed is distance divided by time.')],
      hold: gate.future,
    );
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.lessonPlan,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: "Ohm's law",
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    final started = DateTime.now().add(const Duration(seconds: 2));
    while (service.calls == 0 && DateTime.now().isBefore(started)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(service.calls, 1);
    bloc.newChat();
    gate.complete();
    await Future<void>.delayed(const Duration(milliseconds: 30));

    expect(bloc.current.messages, isEmpty);
    expect(bloc.current.grade, isNull);
    expect(bloc.current.subject, isNull);
    expect(bloc.current.activity, isNull);
    expect(bloc.current.isReplying, isFalse);

    await bloc.send('What is speed?');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(service.calls, 1);
    expect(bloc.current.messages, isEmpty);
  });

  test('document status codes explain why a download failed', () {
    expect(
      skilledAiDownloadFailure(
        ApiDownloadResult(
          statusCode: 401,
          error: 'Please sign in.',
        ),
      ),
      'Please sign in.',
    );
    expect(
      skilledAiDownloadFailure(
        const ApiDownloadResult(
          statusCode: 403,
          error: 'Request origin is not allowed.',
        ),
      ),
      'Request origin is not allowed.',
    );
    expect(
      skilledAiDownloadFailure(
        const ApiDownloadResult(
          statusCode: 404,
          error: 'The generated file is no longer available.',
        ),
      ),
      'The generated file is no longer available.',
    );
    expect(
      skilledAiDownloadFailure(
        const ApiDownloadResult(
          statusCode: 500,
          error: 'AI service temporarily unavailable.',
        ),
      ),
      'AI service temporarily unavailable.',
    );
    expect(skilledAiDownloadName(r'..\secret\Grade_8.docx'), 'Grade_8.docx');
  });

  test('a DOCX download saves the file and can be opened', () async {
    const id = '0123456789abcdef0123456789abcdef';
    final bytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2, 3, 4]);
    final gate = Completer<void>();
    final service = _ScriptedService(
      [
        ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "Your document is ready.",
  "file": {"id": "$id", "filename": "Grade_8_Physics_Lesson_Plan.docx"}
}
'''),
      ],
      downloadResult: ApiDownloadResult(
        statusCode: 200,
        bytes: bytes,
        filename: r'../Grade_8_Physics_Lesson_Plan.docx',
        contentType: skilledAiDocxMime,
      ),
      downloadHold: gate.future,
    );
    final store = _MemoryFiles();
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.lessonPlan,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: "Ohm's law",
      files: store,
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    await _settled(bloc);
    final messageId = bloc.current.messages.last.id;
    final pending = bloc.downloadDocument(messageId);
    final deadline = DateTime.now().add(const Duration(seconds: 2));
    while (bloc.current.downloads[id]?.progress != 0.5 &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(bloc.current.downloads[id]?.inProgress, isTrue);
    expect(bloc.current.downloads[id]?.progress, 0.5);
    gate.complete();
    final outcome = await pending;

    expect(outcome?.ok, isTrue);
    expect(outcome?.message, 'Saved Grade_8_Physics_Lesson_Plan.docx');
    expect(service.downloadEndpoints.single, aiDocument);
    expect(service.downloadBaseUrls.single, AppConfig.aiBaseUrl);
    final body = service.downloadBodies.single;
    expect(body['id'], id);
    expect(body['username'], 'teacher.a@bmhm.test');
    expect(body['auth_token'], 'token-a');
    expect(body['shift'], '1');
    expect(body.containsKey('hrid'), isFalse);
    final savedPath = bloc.current.downloads[id]?.savedPath;
    expect(savedPath, isNotNull);
    expect(await File(savedPath!).readAsBytes(), bytes);
    expect(store.names.single, 'Grade_8_Physics_Lesson_Plan.docx');

    final shared = await bloc.shareDocument(messageId);
    expect(shared?.ok, isTrue);
    expect(store.sharedPath, savedPath);
    await File(savedPath).delete();
  });

  test('a missing document id does not call the download API', () async {
    final service = _ScriptedService([
      ApiCallResult.fromHttp(
        200,
        '{"success":true,"reply":"Ready.","file":{"filename":"Notes.docx"}}',
      ),
    ]);
    final store = _MemoryFiles();
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.worksheet,
      grade: 'Grade 5',
      subject: 'Mathematics',
      topic: 'Fractions',
      files: store,
    );
    addTearDown(bloc.dispose);
    await bloc.startConversation();
    await _settled(bloc);

    final outcome = await bloc.downloadDocument(bloc.current.messages.last.id);
    expect(outcome?.ok, isFalse);
    expect(outcome?.message, 'This document has no file to download.');
    expect(service.downloadCalls, 0);
    expect(store.saved, isEmpty);
  });

  test('an unauthorized teacher cannot download a document', () async {
    await _expectDownloadFailure(
      const ApiDownloadResult(statusCode: 401, error: 'Please sign in.'),
      'Please sign in.',
    );
  });

  test('a failed download keeps the conversation and reports the error', () async {
    await _expectDownloadFailure(
      ApiDownloadResult.network(),
      'The network request failed. Please try again.',
    );
    await _expectDownloadFailure(
      const ApiDownloadResult(
        statusCode: 404,
        error: 'The generated file is no longer available.',
      ),
      'The generated file is no longer available.',
    );
  });

  test('an invalid download response is not saved', () async {
    await _expectDownloadFailure(
      ApiDownloadResult(
        statusCode: 200,
        bytes: Uint8List.fromList(utf8.encode('{"success":true}')),
        contentType: 'application/json',
      ),
      'The document could not be downloaded.',
    );
  });

  test('a second send is ignored while a reply is in progress', () async {
    final service = _ScriptedService(
      [_reply('First answer.')],
      delay: const Duration(milliseconds: 300),
    );
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.chat,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: 'What is force?',
    );
    addTearDown(bloc.dispose);

    expect(await bloc.startConversation(), isTrue);
    expect(bloc.current.isReplying, isTrue);
    await bloc.send('Ask again');
    expect(await bloc.startConversation(), isFalse);
    expect(service.calls, 1);

    await _settled(bloc);
    expect(bloc.current.messages.where((message) => message.fromTeacher), hasLength(1));
  });

  test('a missing token does not call the API', () async {
    teacher = null;
    kToken = null;
    final service = _ScriptedService([_reply('unused')]);
    final bloc = _prepared(
      service,
      activity: SkilledAiActivity.chat,
      grade: 'Grade 8',
      subject: 'Physics',
      topic: 'What is force?',
    );
    addTearDown(bloc.dispose);

    await bloc.startConversation();
    await _settled(bloc);
    expect(service.calls, 0);
    expect(bloc.current.messages.first.text, 'What is force?');
    expect(bloc.current.messages.last.text, 'Please sign in.');
  });

  testWidgets('lesson plan setup shows the API reply, citation, and document id', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final service = _ScriptedService(
      [
        ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "Lesson plan for Grade 8 Physics, focused on Ohm's law.",
  "citations": [{"source": "Physics — Grade 8", "page": 12}],
  "file": {"id": "doc-12", "filename": "Grade_8_Physics_Lesson_Plan.docx"}
}
'''),
      ],
      delay: const Duration(milliseconds: 400),
    );

    await tester.pumpWidget(_app(service));
    await tester.pump();

    await _choose(tester, 'Select grade', 'Grade 8');
    await _choose(tester, 'Select subject', 'Physics');
    await _choose(tester, 'Select activity', 'Lesson Plan');
    expect(find.text('What topic should this cover?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), "Ohm's law");
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text("Ohm's law"), findsOneWidget);
    expect(find.text('Skilled AI is creating your document...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('First, which grade is this for?'), findsOneWidget);
    expect(find.text('Grade 8'), findsOneWidget);
    expect(find.text('Which subject is this for?'), findsOneWidget);
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('What should I help you create?'), findsOneWidget);
    expect(find.text('Lesson Plan'), findsOneWidget);
    expect(find.textContaining('Lesson plan for Grade 8 Physics'), findsOneWidget);
    expect(find.text('TEXTBOOK SOURCES'), findsOneWidget);
    expect(find.textContaining('Physics — Grade 8, p. 12'), findsOneWidget);
    expect(find.textContaining('Grade_8_Physics_Lesson_Plan.docx'), findsOneWidget);
    expect(find.textContaining('Document ID doc-12'), findsOneWidget);
    expect(service.bodies.single['generate'], isTrue);
    expect(service.bodies.single['activity'], 'lesson_plan');
    expect(service.bodies.single.containsKey('history'), isFalse);

    await tester.tap(find.text('New Chat'));
    await tester.pump();

    expect(find.text('First, which grade is this for?'), findsOneWidget);
    expect(find.text('Select grade'), findsOneWidget);
    expect(find.textContaining('Lesson plan for Grade 8 Physics'), findsNothing);
    expect(find.textContaining("Ohm's law"), findsNothing);
    expect(find.text('Grade 8'), findsNothing);
    expect(find.text('Physics'), findsNothing);
  });

  testWidgets('other chat shows the answer and a rate-limit retry', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final service = _ScriptedService([
      ApiCallResult.fromHttp(
        429,
        '{"success":false,"error":"Too many AI requests. Please wait a few minutes."}',
      ),
      ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "A noun names a person, place, or thing.",
  "citations": [{"source": "English — KG I", "page": 4}]
}
'''),
    ]);

    await tester.pumpWidget(_app(service));
    await tester.pump();

    await _choose(tester, 'Select grade', 'KG I');
    await _choose(tester, 'Select subject', 'English');
    await _choose(tester, 'Select activity', 'Other (Chat)');

    expect(find.text('What would you like to ask?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'What is a noun?');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Request failed'), findsOneWidget);
    expect(find.text('Too many AI requests. Please wait a few minutes.'), findsOneWidget);
    expect(find.textContaining('.docx'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('A noun names a person, place, or thing.'), findsOneWidget);
    expect(find.text('TEXTBOOK SOURCES'), findsOneWidget);
    expect(find.text('What is a noun?'), findsOneWidget);
    expect(find.text('Request failed'), findsNothing);
    expect(service.bodies.last['generate'], isFalse);
    expect(service.bodies.last['activity'], 'other');
  });
}

Future<void> _choose(WidgetTester tester, String hint, String option) async {
  expect(find.text(hint), findsOneWidget);
  await tester.tap(find.byType(DropdownButton<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.send_rounded));
  await tester.pumpAndSettle();
}

Widget _app(BaseService service) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider(themeId: 'green')),
      Provider<BaseService>.value(value: service),
    ],
    child: MaterialApp(
      home: Builder(builder: SkilledAiPage.create),
    ),
  );
}

ApiCallResult _reply(String text) {
  return ApiCallResult.fromHttp(
    200,
    jsonEncode({'success': true, 'reply': text}),
  );
}

SkilledAiBloc _prepared(
  _ScriptedService service, {
  required SkilledAiActivity activity,
  required String grade,
  required String subject,
  required String topic,
  SkilledAiFiles? files,
}) {
  final bloc = SkilledAiBloc(service: service, files: files);
  bloc.selectGrade(grade);
  bloc.selectSubject(subject);
  bloc.selectActivity(activity);
  bloc.updateDraft(topic);
  return bloc;
}

Future<void> _settled(SkilledAiBloc bloc) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (bloc.current.isReplying && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(bloc.current.isReplying, isFalse);
}

Future<void> _expectRequest({
  required SkilledAiActivity activity,
  required String grade,
  required String subject,
  required String topic,
  required bool generate,
  required String activityKey,
  required String promptStart,
}) async {
  final service = _ScriptedService([
    ApiCallResult.fromHttp(200, '''
{
  "success": true,
  "reply": "Ready.",
  "file": {"id": "file-1", "filename": "Class_Notes.docx"}
}
'''),
  ]);
  final bloc = _prepared(
    service,
    activity: activity,
    grade: grade,
    subject: subject,
    topic: topic,
  );
  addTearDown(bloc.dispose);
  await bloc.startConversation();
  await _settled(bloc);

  final body = service.bodies.single;
  expect(body['generate'], generate);
  expect(body['activity'], activityKey);
  expect(body['message'], startsWith(promptStart));
  expect(body['message'], contains('Grade: $grade'));
  expect(body['message'], contains('Subject: $subject'));
  expect(body['message'], contains('Topic / focus: $topic'));
  expect(body.containsKey('hrid'), isFalse);
  expect(body['auth_token'], 'token-a');
  expect(service.timeouts.single, SkilledAiBloc.documentTimeout);
  expect(bloc.current.messages.last.documentId, 'file-1');
  expect(bloc.current.messages.last.documentName, 'Class_Notes.docx');
  expect(bloc.current.messages.first.text, topic);
}

Future<void> _expectFailure(ApiCallResult result, String message) async {
  final service = _ScriptedService([result]);
  final bloc = _prepared(
    service,
    activity: SkilledAiActivity.chat,
    grade: 'Grade 8',
    subject: 'Physics',
    topic: 'What is force?',
  );
  addTearDown(bloc.dispose);
  await bloc.startConversation();
  await _settled(bloc);
  expect(bloc.current.messages.first.text, 'What is force?');
  expect(bloc.current.messages.first.fromTeacher, isTrue);
  expect(bloc.current.messages.last.isError, isTrue);
  expect(bloc.current.messages.last.canRetry, isTrue);
  expect(bloc.current.messages.last.text, message);
}

Future<void> _expectDownloadFailure(ApiDownloadResult result, String message) async {
  const id = 'abcdefabcdefabcdefabcdefabcdefab';
  final service = _ScriptedService(
    [
      ApiCallResult.fromHttp(
        200,
        '{"success":true,"reply":"Ready.","file":{"id":"$id","filename":"Quiz.docx"}}',
      ),
    ],
    downloadResult: result,
  );
  final store = _MemoryFiles();
  final bloc = _prepared(
    service,
    activity: SkilledAiActivity.quiz,
    grade: 'Grade 6',
    subject: 'Biology',
    topic: 'Cells',
    files: store,
  );
  addTearDown(bloc.dispose);
  await bloc.startConversation();
  await _settled(bloc);
  final outcome = await bloc.downloadDocument(bloc.current.messages.last.id);
  expect(outcome?.ok, isFalse);
  expect(outcome?.message, message);
  expect(bloc.current.messages.first.text, 'Cells');
  expect(store.saved, isEmpty);
  expect(service.downloadBodies.single.containsKey('hrid'), isFalse);
}

class _MemoryFiles implements SkilledAiFiles {
  final saved = <String, Uint8List>{};
  final names = <String>[];
  String? sharedPath;

  @override
  Future<String> saveDocx(Uint8List bytes, String filename) async {
    final path = '${Directory.systemTemp.path}/skilled-ai-$filename';
    await File(path).writeAsBytes(bytes);
    saved[path] = bytes;
    names.add(filename);
    return path;
  }

  @override
  Future<void> shareDocx(String path, String filename) async {
    sharedPath = path;
  }
}

class _ScriptedService implements BaseService {
  _ScriptedService(
    this.results, {
    this.delay = Duration.zero,
    this.hold,
    this.downloadResult,
    this.downloadHold,
  });

  final List<ApiCallResult> results;
  final Duration delay;
  final Future<void>? hold;
  final ApiDownloadResult? downloadResult;
  final Future<void>? downloadHold;
  final bodies = <Map<String, dynamic>>[];
  final downloadBodies = <Map<String, dynamic>>[];
  final endpoints = <String>[];
  final downloadEndpoints = <String>[];
  final baseUrls = <String?>[];
  final downloadBaseUrls = <String?>[];
  final timeouts = <Duration>[];
  int calls = 0;
  int downloadCalls = 0;

  @override
  Future<ApiCallResult> postJson(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    Map<String, String>? extraHeaders,
  }) async {
    calls++;
    endpoints.add(endPoint);
    baseUrls.add(baseUrl);
    timeouts.add(timeout);
    if (body != null) bodies.add(Map<String, dynamic>.from(body));
    if (hold != null) await hold;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final index = calls - 1;
    return results[index < results.length ? index : results.length - 1];
  }

  @override
  Future<ApiDownloadResult> downloadBytes(
    String endPoint, {
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 60),
    String? baseUrl,
    void Function(int received, int? total)? onProgress,
  }) async {
    downloadCalls++;
    downloadEndpoints.add(endPoint);
    downloadBaseUrls.add(baseUrl);
    if (body != null) downloadBodies.add(Map<String, dynamic>.from(body));
    onProgress?.call(4, 8);
    if (downloadHold != null) await downloadHold;
    return downloadResult ?? ApiDownloadResult.network();
  }

  @override
  Future execute(
    BuildContext context,
    String endPoint, {
    Method method = Method.get,
    Map<String, dynamic>? body,
    bool showLoading = true,
    bool isSetting = false,
    bool showSnackBar = true,
  }) {
    throw UnimplementedError();
  }

  @override
  Future executeDioMultipart(
    BuildContext context,
    String endPoint, {
    required Map<String, dynamic> fields,
    List<int>? fileBytes,
    String fileField = 'file',
    String filename = 'upload.jpg',
    bool showLoading = true,
    bool showSnackBar = true,
  }) {
    throw UnimplementedError();
  }

  @override
  Future executeMultiPart(
    BuildContext context,
    String endPoint, {
    Map<String, String>? body,
    String? filePath,
    String fileField = 'attachment',
    bool showLoading = true,
    bool showSnackBar = true,
  }) {
    throw UnimplementedError();
  }
}
