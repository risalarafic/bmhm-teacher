class StudyMaterial {
  const StudyMaterial({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.classLabel,
    required this.date,
    this.description = '',
    this.fileName = '',
    this.filePath = '',
  });

  final String id;
  final String title;
  final String subjectName;
  final String classLabel;
  final String description;
  final DateTime date;
  final String fileName;
  final String filePath;

  String get subjectKey => '$subjectName||$classLabel';

  bool get hasFile => filePath.isNotEmpty || fileName.isNotEmpty;

  String get fileType {
    if (!hasFile) return 'note';
    final name = (fileName.isNotEmpty ? fileName : filePath).toLowerCase();
    if (name.endsWith('.pdf')) return 'pdf';
    if (name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png') ||
        name.endsWith('.gif') ||
        name.endsWith('.webp') ||
        name.endsWith('.heic')) {
      return 'image';
    }
    if (name.endsWith('.doc') || name.endsWith('.docx')) return 'doc';
    if (name.endsWith('.ppt') || name.endsWith('.pptx')) return 'ppt';
    if (name.endsWith('.xls') || name.endsWith('.xlsx')) return 'excel';
    if (name.endsWith('.mp4') || name.endsWith('.mov')) return 'video';
    return 'file';
  }

  String get fileTypeLabel {
    switch (fileType) {
      case 'note':
        return 'Note';
      case 'image':
        return 'Image';
      default:
        return fileType.toUpperCase();
    }
  }

  StudyMaterial copyWith({
    String? id,
    String? title,
    String? subjectName,
    String? classLabel,
    String? description,
    DateTime? date,
    String? fileName,
    String? filePath,
  }) {
    return StudyMaterial(
      id: id ?? this.id,
      title: title ?? this.title,
      subjectName: subjectName ?? this.subjectName,
      classLabel: classLabel ?? this.classLabel,
      description: description ?? this.description,
      date: date ?? this.date,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
    );
  }

  factory StudyMaterial.fromJson(Map<String, dynamic> json) {
    return StudyMaterial(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subjectName: json['subjectName']?.toString() ?? '',
      classLabel: json['classLabel']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      fileName: json['fileName']?.toString() ?? '',
      filePath: json['filePath']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    final day = DateTime(date.year, date.month, date.day);
    return {
      'id': id,
      'title': title,
      'subjectName': subjectName,
      'classLabel': classLabel,
      'description': description,
      'date': day.toIso8601String(),
      'fileName': fileName,
      'filePath': filePath,
    };
  }
}
