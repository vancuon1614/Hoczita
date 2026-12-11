class CustomFlashcard {
  final String id;
  final String userId;
  final String documentId;
  final String word;
  final String meaning;
  final String note;
  final String example;
  final String? imagePath;
  final String? localImagePath;
  final DateTime createdAt;

  const CustomFlashcard({
    required this.id,
    required this.userId,
    required this.documentId,
    required this.word,
    required this.meaning,
    this.note = '',
    this.example = '',
    this.imagePath,
    this.localImagePath,
    required this.createdAt,
  });

  CustomFlashcard copyWith({
    String? word,
    String? meaning,
    String? note,
    String? example,
    String? imagePath,
    String? localImagePath,
    bool clearImage = false,
  }) {
    return CustomFlashcard(
      id: id,
      userId: userId,
      documentId: documentId,
      word: word ?? this.word,
      meaning: meaning ?? this.meaning,
      note: note ?? this.note,
      example: example ?? this.example,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      localImagePath:
          clearImage ? null : (localImagePath ?? this.localImagePath),
      createdAt: createdAt,
    );
  }

  factory CustomFlashcard.fromJson(Map<String, dynamic> json) {
    return CustomFlashcard(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      documentId: json['document_id']?.toString() ?? '',
      word: json['word']?.toString() ?? '',
      meaning: json['meaning']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      example: json['example']?.toString() ?? '',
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
      'document_id': documentId,
      'word': word,
      'meaning': meaning,
      'note': note,
      'example': example,
      'image_path': imagePath,
      'local_image_path': localImagePath,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
