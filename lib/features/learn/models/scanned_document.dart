class ScannedDocument {
  bool get isMath => subject.trim() == 'Toán học';
  final String id;
  final String userId;
  final String title;
  final String subject;
  final String rawText;
  final String? imagePath;
  final String? localImagePath;
  final DateTime createdAt;

  const ScannedDocument({
    required this.id,
    required this.userId,
    required this.title,
    required this.subject,
    required this.rawText,
    this.imagePath,
    this.localImagePath,
    required this.createdAt,
  });

  factory ScannedDocument.fromJson(Map<String, dynamic> json) {
    return ScannedDocument(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Tài liệu không tên',
      subject: json['subject']?.toString() ?? 'Tiếng Anh',
      rawText: json['raw_text']?.toString() ?? '',
      imagePath: json['image_path']?.toString(),
      localImagePath: json['local_image_path']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'subject': subject,
      'raw_text': rawText,
      'image_path': imagePath,
      'local_image_path': localImagePath,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
