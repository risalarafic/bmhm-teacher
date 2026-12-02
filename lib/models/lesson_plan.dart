class LessonPlan {
  const LessonPlan({
    required this.id,
    required this.subjectName,
    required this.classLabel,
    required this.topic,
    required this.date,
    this.page = '',
    this.objectives = '',
    this.activities = '',
  });

  final String id;
  final String subjectName;
  final String classLabel;
  final String topic;
  final DateTime date;
  final String page;
  final String objectives;
  final String activities;

  String get subjectKey => '$subjectName||$classLabel';

  LessonPlan copyWith({
    String? id,
    String? subjectName,
    String? classLabel,
    String? topic,
    DateTime? date,
    String? page,
    String? objectives,
    String? activities,
  }) {
    return LessonPlan(
      id: id ?? this.id,
      subjectName: subjectName ?? this.subjectName,
      classLabel: classLabel ?? this.classLabel,
      topic: topic ?? this.topic,
      date: date ?? this.date,
      page: page ?? this.page,
      objectives: objectives ?? this.objectives,
      activities: activities ?? this.activities,
    );
  }

  factory LessonPlan.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date']?.toString() ?? '';
    return LessonPlan(
      id: json['id']?.toString() ?? '',
      subjectName: json['subjectName']?.toString() ?? '',
      classLabel: json['classLabel']?.toString() ?? '',
      topic: json['topic']?.toString() ?? '',
      date: DateTime.tryParse(rawDate) ?? DateTime.now(),
      page: json['page']?.toString() ?? '',
      objectives: json['objectives']?.toString() ?? '',
      activities: json['activities']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    final day = DateTime(date.year, date.month, date.day);
    return {
      'id': id,
      'subjectName': subjectName,
      'classLabel': classLabel,
      'topic': topic,
      'date': day.toIso8601String(),
      'page': page,
      'objectives': objectives,
      'activities': activities,
    };
  }
}
