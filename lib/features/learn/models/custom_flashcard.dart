class CustomFlashcard {
  final String id;
  final String userId;
  final String documentId;
  final String word;
  final String meaning;
  final DateTime createdAt;

  const CustomFlashcard({
    required this.id,
    required this.userId,
    required this.documentId,
    required this.word,
    required this.meaning,
    required this.createdAt,
  });

  factory CustomFlashcard.fromJson(Map<String, dynamic> json) {
    return CustomFlashcard(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      documentId: json['document_id']?.toString() ?? '',
      word: json['word']?.toString() ?? '',
      meaning: json['meaning']?.toString() ?? '',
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
      'created_at': createdAt.toIso8601String(),
    };
  }
}
