class AssessmentMark {
  const AssessmentMark({
    required this.studentId,
    required this.roll,
    required this.name,
    this.score,
  });

  final String studentId;
  final int roll;
  final String name;
  final int? score;

  AssessmentMark copyWith({int? score, bool clearScore = false}) {
    return AssessmentMark(
      studentId: studentId,
      roll: roll,
      name: name,
      score: clearScore ? null : (score ?? this.score),
    );
  }

  factory AssessmentMark.fromJson(Map<String, dynamic> json) {
    final rawScore = json['score'];
    return AssessmentMark(
      studentId: json['studentId']?.toString() ?? '',
      roll: int.tryParse('${json['roll']}') ?? 0,
      name: json['name']?.toString() ?? '',
      score: rawScore == null ? null : int.tryParse('$rawScore'),
    );
  }

  Map<String, dynamic> toJson() {
    return {'studentId': studentId, 'roll': roll, 'name': name, 'score': score};
  }
}

class AssessmentTypes {
  AssessmentTypes._();

  static const classTest = 'Class Test';
  static const quiz = 'Quiz';
  static const project = 'Project';
  static const oral = 'Oral';
  static const assignment = 'Assignment';

  static const values = [classTest, quiz, project, oral, assignment];
}

class Assessment {
  const Assessment({
    required this.id,
    required this.title,
    required this.type,
    required this.subjectName,
    required this.classLabel,
    required this.date,
    required this.maxMarks,
    this.marks = const [],
  });

  final String id;
  final String title;
  final String type;
  final String subjectName;
  final String classLabel;
  final DateTime date;
  final int maxMarks;
  final List<AssessmentMark> marks;

  int get markedCount => marks.where((mark) => mark.score != null).length;

  double? get average {
    final scored = marks.where((mark) => mark.score != null).toList();
    if (scored.isEmpty) return null;
    final total = scored.fold<int>(0, (sum, mark) => sum + mark.score!);
    return total / scored.length;
  }

  int? get highest {
    final scored = marks.where((mark) => mark.score != null).toList();
    if (scored.isEmpty) return null;
    return scored.map((mark) => mark.score!).reduce((a, b) => a > b ? a : b);
  }

  Assessment withRoster(List<AssessmentMark> roster) {
    if (roster.isEmpty) return this;
    final byId = {for (final mark in marks) mark.studentId: mark};
    return copyWith(
      marks: [
        for (final student in roster)
          AssessmentMark(
            studentId: student.studentId,
            roll: student.roll,
            name: student.name,
            score: byId[student.studentId]?.score,
          ),
      ],
    );
  }

  bool sameMarks(Assessment other) {
    if (marks.length != other.marks.length) return false;
    for (var i = 0; i < marks.length; i++) {
      final current = marks[i];
      final next = other.marks[i];
      if (current.studentId != next.studentId ||
          current.roll != next.roll ||
          current.name != next.name ||
          current.score != next.score) {
        return false;
      }
    }
    return true;
  }

  Assessment copyWith({
    String? id,
    String? title,
    String? type,
    String? subjectName,
    String? classLabel,
    DateTime? date,
    int? maxMarks,
    List<AssessmentMark>? marks,
  }) {
    return Assessment(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      subjectName: subjectName ?? this.subjectName,
      classLabel: classLabel ?? this.classLabel,
      date: date ?? this.date,
      maxMarks: maxMarks ?? this.maxMarks,
      marks: marks ?? this.marks,
    );
  }

  factory Assessment.fromJson(Map<String, dynamic> json) {
    final rawMarks = json['marks'];
    return Assessment(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: json['type']?.toString() ?? AssessmentTypes.classTest,
      subjectName: json['subjectName']?.toString() ?? '',
      classLabel: json['classLabel']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      maxMarks: int.tryParse('${json['maxMarks']}') ?? 20,
      marks: rawMarks is List
          ? rawMarks
                .whereType<Map>()
                .map(
                  (item) =>
                      AssessmentMark.fromJson(Map<String, dynamic>.from(item)),
                )
                .where(
                  (mark) => mark.studentId.isNotEmpty && mark.name.isNotEmpty,
                )
                .toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    final day = DateTime(date.year, date.month, date.day);
    return {
      'id': id,
      'title': title,
      'type': type,
      'subjectName': subjectName,
      'classLabel': classLabel,
      'date': day.toIso8601String(),
      'maxMarks': maxMarks,
      'marks': marks.map((mark) => mark.toJson()).toList(),
    };
  }
}

String assessmentGrade(int? score, int maxMarks) {
  if (score == null || maxMarks <= 0) return '—';
  final percent = (score / maxMarks) * 100;
  if (percent >= 80) return 'A+';
  if (percent >= 70) return 'A';
  if (percent >= 60) return 'A-';
  if (percent >= 50) return 'B';
  if (percent >= 40) return 'C';
  if (percent >= 33) return 'D';
  return 'F';
}

String formatAssessmentAverage(double? value) {
  if (value == null) return '—';
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
