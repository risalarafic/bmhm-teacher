enum SkilledAiActivity { lessonPlan, worksheet, quiz, chat }

const skilledAiGrades = [
  'KG I',
  'KG II',
  'Grade 1',
  'Grade 2',
  'Grade 3',
  'Grade 4',
  'Grade 5',
  'Grade 6',
  'Grade 7',
  'Grade 8',
  'Grade 9',
  'Grade 10',
  'Grade 11',
  'Grade 12',
];

const skilledAiSubjects = [
  'Mathematics',
  'English',
  'Arabic',
  'Bangla I',
  'Bangla II',
  'General Science',
  'Physics',
  'Chemistry',
  'Biology',
  'Islamic Studies',
  'Social Studies',
  'Computer Science',
  'Art',
  'Physical Education',
];

extension SkilledAiActivityLabel on SkilledAiActivity {
  String get label {
    switch (this) {
      case SkilledAiActivity.lessonPlan:
        return 'Lesson Plan';
      case SkilledAiActivity.worksheet:
        return 'Worksheet';
      case SkilledAiActivity.quiz:
        return 'Quiz';
      case SkilledAiActivity.chat:
        return 'Other (Chat)';
    }
  }

  bool get createsDocument => this != SkilledAiActivity.chat;

  String get requestKey {
    switch (this) {
      case SkilledAiActivity.lessonPlan:
        return 'lesson_plan';
      case SkilledAiActivity.worksheet:
        return 'worksheet';
      case SkilledAiActivity.quiz:
        return 'quiz';
      case SkilledAiActivity.chat:
        return 'other';
    }
  }

  String get prompt {
    switch (this) {
      case SkilledAiActivity.lessonPlan:
        return 'Create a downloadable Microsoft Word lesson plan document using these details:\n';
      case SkilledAiActivity.worksheet:
        return 'Create a downloadable Microsoft Word worksheet document using these details:\n';
      case SkilledAiActivity.quiz:
        return 'Create a downloadable Microsoft Word quiz document using these details:\n';
      case SkilledAiActivity.chat:
        return "Answer the teacher's question clearly for classroom use.\n";
    }
  }
}

class AiDownloadOutcome {
  const AiDownloadOutcome({required this.ok, required this.message});

  final bool ok;
  final String message;
}

class AiDocumentDownload {
  const AiDocumentDownload({
    this.inProgress = false,
    this.progress,
    this.savedPath,
    this.error,
  });

  final bool inProgress;
  final double? progress;
  final String? savedPath;
  final String? error;
}

class AiCitation {
  const AiCitation({required this.source, this.page});

  final String source;
  final String? page;

  String get label {
    final pageLabel = page?.trim() ?? '';
    if (pageLabel.isEmpty) return source;
    return '$source, p. $pageLabel';
  }
}

class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.text,
    required this.fromTeacher,
    required this.sentAt,
    this.citations = const [],
    this.documentName,
    this.documentId,
    this.isError = false,
    this.canRetry = false,
  });

  final String id;
  final String text;
  final bool fromTeacher;
  final DateTime sentAt;
  final List<AiCitation> citations;
  final String? documentName;
  final String? documentId;
  final bool isError;
  final bool canRetry;

  AiChatMessage copyWith({bool? canRetry}) {
    return AiChatMessage(
      id: id,
      text: text,
      fromTeacher: fromTeacher,
      sentAt: sentAt,
      citations: citations,
      documentName: documentName,
      documentId: documentId,
      isError: isError,
      canRetry: canRetry ?? this.canRetry,
    );
  }
}
