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
  final int masteryLevel;
  final int reviewCount;
  final DateTime? nextReviewAt;
  final DateTime? lastReviewedAt;
  final bool isUnmastered;
  final int unmasteredStreak;
  final String? unmasteredLastCorrectDate;

  bool needsReview(DateTime now) =>
      isUnmastered ||
      nextReviewAt == null ||
      nextReviewAt!.toLocal().isBefore(
        DateTime(now.year, now.month, now.day + 1),
      );

  String get masteryLabel => isUnmastered
      ? 'Chưa thuộc'
      : const ['Mới', 'Cần ôn', 'Khá nhớ', 'Đã thuộc'][masteryLevel.clamp(0, 3)];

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
    this.masteryLevel = 0,
    this.reviewCount = 0,
    this.nextReviewAt,
    this.lastReviewedAt,
    this.isUnmastered = false,
    this.unmasteredStreak = 0,
    this.unmasteredLastCorrectDate,
  });

  CustomFlashcard copyWith({
    String? word,
    String? meaning,
    String? note,
    String? example,
    String? imagePath,
    String? localImagePath,
    bool clearImage = false,
    int? masteryLevel,
    int? reviewCount,
    DateTime? nextReviewAt,
    DateTime? lastReviewedAt,
    bool? isUnmastered,
    int? unmasteredStreak,
    String? unmasteredLastCorrectDate,
    bool clearUnmasteredDate = false,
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
      localImagePath: clearImage
          ? null
          : (localImagePath ?? this.localImagePath),
      createdAt: createdAt,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      reviewCount: reviewCount ?? this.reviewCount,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      isUnmastered: isUnmastered ?? this.isUnmastered,
      unmasteredStreak: unmasteredStreak ?? this.unmasteredStreak,
      unmasteredLastCorrectDate: clearUnmasteredDate
          ? null
          : (unmasteredLastCorrectDate ?? this.unmasteredLastCorrectDate),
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
      masteryLevel: ((json['mastery_level'] as num?)?.toInt() ?? 0).clamp(0, 3),
      reviewCount: ((json['review_count'] as num?)?.toInt() ?? 0).clamp(
        0,
        1 << 31,
      ),
      nextReviewAt: DateTime.tryParse(json['next_review_at']?.toString() ?? ''),
      lastReviewedAt: DateTime.tryParse(
        json['last_reviewed_at']?.toString() ?? '',
      ),
      isUnmastered: json['is_unmastered'] == true,
      unmasteredStreak: ((json['unmastered_streak'] as num?)?.toInt() ?? 0)
          .clamp(0, 3),
      unmasteredLastCorrectDate:
          json['unmastered_last_correct_date']?.toString(),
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
      'mastery_level': masteryLevel,
      'review_count': reviewCount,
      'next_review_at': nextReviewAt?.toIso8601String(),
      'last_reviewed_at': lastReviewedAt?.toIso8601String(),
      'is_unmastered': isUnmastered,
      'unmastered_streak': unmasteredStreak,
      'unmastered_last_correct_date': unmasteredLastCorrectDate,
    };
  }
}
