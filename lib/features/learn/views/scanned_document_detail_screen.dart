import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../game/views/custom_ocr_game_hub_screen.dart';
import '../models/custom_flashcard.dart';
import '../models/scanned_document.dart';
import '../services/custom_flashcard_service.dart';
import '../services/scanned_document_service.dart';
import 'create_flashcards_from_doc_screen.dart';
import 'math_document_screen.dart';

class ScannedDocumentDetailScreen extends StatefulWidget {
  final ScannedDocument document;
  final Future<void> Function(ScannedDocument doc)? onCreateFlashcards;

  const ScannedDocumentDetailScreen({
    super.key,
    required this.document,
    this.onCreateFlashcards,
  });

  @override
  State<ScannedDocumentDetailScreen> createState() =>
      _ScannedDocumentDetailScreenState();
}

class _ScannedDocumentDetailScreenState
    extends State<ScannedDocumentDetailScreen> {
  bool _dueOnly = false;
  final Set<String> _reviewingCardIds = {};

  Future<void> _reviewCard(CustomFlashcard card, bool remembered) async {
    if (_reviewingCardIds.contains(card.id)) return;
    setState(() => _reviewingCardIds.add(card.id));
    try {
      final updated = await CustomFlashcardService.instance.recordReviewResult(
        card.id,
        remembered: remembered,
      );
      if (mounted) {
        setState(
          () => _savedCards = _savedCards
              .map((item) => item.id == card.id ? updated : item)
              .toList(),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa thể lưu kết quả ôn. Hãy thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _reviewingCardIds.remove(card.id));
    }
  }

  static const _previewLines = 4;
  static const _previewCardCount = 10;
  bool _isTextExpanded = false;
  bool _areCardsExpanded = false;
  String? _signedUrl;
  bool _isDeleting = false;
  List<CustomFlashcard> _savedCards = [];
  final Map<String, String> _cardImageUrls = {};
  final ImagePicker _picker = ImagePicker();
  bool _isLoadingCards = true;

  @override
  void initState() {
    super.initState();
    if (widget.document.isMath) return;
    _loadSignedUrl();
    _loadSavedCards();
  }

  Future<void> _loadSavedCards() async {
    final cards = await CustomFlashcardService.instance.getFlashcardsByDocument(
      widget.document.id,
    );
    if (!mounted) return;
    setState(() {
      _savedCards = cards;
      _isLoadingCards = false;
    });
    for (final c in cards) {
      if (c.imagePath != null &&
          c.imagePath!.isNotEmpty &&
          !_cardImageUrls.containsKey(c.id)) {
        final url = await ScannedDocumentService.instance.getSignedImageUrl(
          c.imagePath,
        );
        if (mounted && url != null) {
          setState(() => _cardImageUrls[c.id] = url);
        }
      }
    }
  }

  Future<void> _editCard(CustomFlashcard card) async {
    final result =
        await showDialog<
          ({
            String word,
            String meaning,
            String note,
            String example,
            File? newImage,
            bool clearImage,
          })
        >(
          context: context,
          builder: (_) => _EditFlashcardDialog(card: card, picker: _picker),
        );

    if (result == null || !mounted) return;
    await CustomFlashcardService.instance.updateFlashcard(
      card,
      word: result.word,
      meaning: result.meaning,
      note: result.note,
      example: result.example,
      newImageFile: result.newImage,
      clearImage: result.clearImage,
    );
    _cardImageUrls.remove(card.id);
    await _loadSavedCards();
  }

  Future<void> _deleteCard(CustomFlashcard card) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa Flashcard?'),
        content: Text('Bạn có chắc muốn xóa thẻ "${card.word}" không?'),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await CustomFlashcardService.instance.deleteFlashcard(card);
    _cardImageUrls.remove(card.id);
    await _loadSavedCards();
  }

  Widget _buildCardThumbnail(CustomFlashcard card) {
    final localPath = card.localImagePath;
    if (localPath != null && File(localPath).existsSync()) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(localPath),
            height: 110,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    final signed = _cardImageUrls[card.id];
    if (signed != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CachedNetworkImage(
            imageUrl: signed,
            height: 110,
            width: double.infinity,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  void dispose() {
    TtsService.instance.stopAll();
    super.dispose();
  }

  Future<void> _loadSignedUrl() async {
    if (widget.document.imagePath != null) {
      final url = await ScannedDocumentService.instance.getSignedImageUrl(
        widget.document.imagePath,
      );
      if (mounted && url != null) {
        setState(() => _signedUrl = url);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xoá tài liệu?'),
        content: const Text('Bạn có chắc muốn xoá file này không?'),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isDeleting = true);
    await ScannedDocumentService.instance.deleteDocument(widget.document);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Widget _buildImagePreview() {
    final localPath = widget.document.localImagePath;
    if (localPath != null && File(localPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(
          File(localPath),
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }
    if (_signedUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CachedNetworkImage(
          imageUrl: _signedUrl!,
          height: 200,
          width: double.infinity,
          fit: BoxFit.cover,
          placeholder: (_, _) => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (_, _, _) => const SizedBox.shrink(),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    if (doc.isMath) return MathDocumentScreen(document: doc);
    final visibleCards = _dueOnly
        ? _savedCards.where((card) => card.needsReview(DateTime.now())).toList()
        : _savedCards;
    final hiddenCardCount = visibleCards.length - _previewCardCount;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(
          doc.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Xoá tài liệu',
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete_outline_rounded),
            onPressed: _isDeleting ? null : _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildImagePreview(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Chip(
                        label: Text(doc.subject),
                        backgroundColor: Colors.blue.shade50,
                        labelStyle: const TextStyle(
                          color: Color(0xFF0047AB),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Nghe phát âm',
                        onPressed: () => doc.subject == 'Tiếng Anh'
                            ? TtsService.instance.speakEnglish(doc.rawText)
                            : TtsService.instance.speakVietnamese(doc.rawText),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final style = DefaultTextStyle.of(
                        context,
                      ).style.merge(const TextStyle(fontSize: 15, height: 1.5));
                      final painter = TextPainter(
                        text: TextSpan(text: doc.rawText, style: style),
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                        locale: Localizations.maybeLocaleOf(context),
                        maxLines: _previewLines,
                        ellipsis: '…',
                      )..layout(maxWidth: constraints.maxWidth);
                      final hasMore = painter.didExceedMaxLines;
                      painter.dispose();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isTextExpanded || !hasMore)
                            SelectableText(doc.rawText, style: style)
                          else
                            Text(
                              doc.rawText,
                              style: style,
                              maxLines: _previewLines,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (hasMore)
                            TextButton(
                              onPressed: () => setState(
                                () => _isTextExpanded = !_isTextExpanded,
                              ),
                              child: Text(
                                _isTextExpanded
                                    ? 'Thu gọn văn bản'
                                    : 'Xem toàn bộ văn bản',
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (!_isLoadingCards && _savedCards.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.style_rounded,
                          color: Color(0xFF0047AB),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Flashcard đã lưu (${_savedCards.length})',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0047AB),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FilterChip(
                      label: const Text('Cần ôn hôm nay'),
                      selected: _dueOnly,
                      onSelected: (value) => setState(() => _dueOnly = value),
                    ),
                    if (visibleCards.isEmpty)
                      const Text('Không có thẻ cần ôn hôm nay.'),
                    ...(_areCardsExpanded
                            ? visibleCards
                            : visibleCards.take(_previewCardCount))
                        .map(
                          (card) => Container(
                            key: ValueKey('saved-flashcard-${card.id}'),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${card.word} — ${card.meaning}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.5,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Nghe từ này',
                                      icon: const Icon(
                                        Icons.volume_up_rounded,
                                        size: 18,
                                        color: Color(0xFF0047AB),
                                      ),
                                      onPressed: () =>
                                          doc.subject == 'Tiếng Anh'
                                          ? TtsService.instance.speakEnglish(
                                              card.word,
                                            )
                                          : TtsService.instance.speakVietnamese(
                                              card.word,
                                            ),
                                    ),
                                    IconButton(
                                      tooltip: 'Chỉnh sửa thẻ',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: Color(0xFF475569),
                                      ),
                                      onPressed:
                                          _reviewingCardIds.contains(card.id)
                                          ? null
                                          : () => _editCard(card),
                                    ),
                                    IconButton(
                                      tooltip: 'Xóa thẻ',
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed:
                                          _reviewingCardIds.contains(card.id)
                                          ? null
                                          : () => _deleteCard(card),
                                    ),
                                  ],
                                ),
                                _buildCardThumbnail(card),
                                Text(card.masteryLabel),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed:
                                          _reviewingCardIds.contains(card.id)
                                          ? null
                                          : () => _reviewCard(card, false),
                                      child: const Text('Cần ôn lại'),
                                    ),
                                    FilledButton(
                                      onPressed:
                                          _reviewingCardIds.contains(card.id)
                                          ? null
                                          : () => _reviewCard(card, true),
                                      child: const Text('Đã thuộc'),
                                    ),
                                  ],
                                ),
                                if (card.note.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Ghi chú: ${card.note}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                                if (card.example.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Ví dụ: ${card.example}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontStyle: FontStyle.italic,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    if (hiddenCardCount > 0)
                      Center(
                        child: TextButton(
                          onPressed: () => setState(
                            () => _areCardsExpanded = !_areCardsExpanded,
                          ),
                          child: Text(
                            _areCardsExpanded
                                ? 'Thu gọn danh sách thẻ'
                                : 'Xem thêm $hiddenCardCount thẻ',
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CustomOcrGameHubScreen(
                              documentTitle: doc.title,
                              cards: _savedCards,
                              subject: doc.subject,
                              dueOnly: _dueOnly,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.sports_esports_rounded),
                      label: Text(
                        'Ôn & Chơi lại ${_savedCards.length} Flashcard',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: () async {
                if (widget.onCreateFlashcards != null) {
                  await widget.onCreateFlashcards!(doc);
                } else {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CreateFlashcardsFromDocScreen(document: doc),
                    ),
                  );
                }
                _loadSavedCards();
              },
              icon: const Icon(Icons.style_rounded),
              label: Text(
                _savedCards.isEmpty
                    ? 'Tạo Flashcard & Chơi Game từ tài liệu này'
                    : 'Thêm Flashcard mới từ tài liệu này',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0047AB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditFlashcardDialog extends StatefulWidget {
  final CustomFlashcard card;
  final ImagePicker picker;

  const _EditFlashcardDialog({required this.card, required this.picker});

  @override
  State<_EditFlashcardDialog> createState() => _EditFlashcardDialogState();
}

class _EditFlashcardDialogState extends State<_EditFlashcardDialog> {
  late final TextEditingController _wordCtrl;
  late final TextEditingController _meaningCtrl;
  late final TextEditingController _noteCtrl;
  late final TextEditingController _exampleCtrl;
  File? _newImage;
  bool _clearImage = false;

  @override
  void initState() {
    super.initState();
    _wordCtrl = TextEditingController(text: widget.card.word);
    _meaningCtrl = TextEditingController(text: widget.card.meaning);
    _noteCtrl = TextEditingController(text: widget.card.note);
    _exampleCtrl = TextEditingController(text: widget.card.example);
  }

  @override
  void dispose() {
    _wordCtrl.dispose();
    _meaningCtrl.dispose();
    _noteCtrl.dispose();
    _exampleCtrl.dispose();
    super.dispose();
  }

  bool get _hasImage =>
      _newImage != null ||
      (!_clearImage &&
          (widget.card.localImagePath != null ||
              widget.card.imagePath != null));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Chỉnh sửa Flashcard'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _wordCtrl,
              decoration: const InputDecoration(
                labelText: 'Từ vựng *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _meaningCtrl,
              decoration: const InputDecoration(
                labelText: 'Nghĩa tiếng Việt *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Ghi chú / Text thêm',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _exampleCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Câu ví dụ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await widget.picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 80,
                        maxWidth: 1024,
                      );
                      if (picked != null && mounted) {
                        setState(() {
                          _newImage = File(picked.path);
                          _clearImage = false;
                        });
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(_hasImage ? 'Đổi ảnh thẻ' : 'Thêm ảnh thẻ'),
                  ),
                ),
                if (_hasImage)
                  IconButton(
                    tooltip: 'Xóa ảnh',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                    ),
                    onPressed: () => setState(() {
                      _newImage = null;
                      _clearImage = true;
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Huỷ'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0047AB),
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final word = _wordCtrl.text.trim();
            final meaning = _meaningCtrl.text.trim();
            if (word.isEmpty || meaning.isEmpty) return;
            Navigator.pop(context, (
              word: word,
              meaning: meaning,
              note: _noteCtrl.text.trim(),
              example: _exampleCtrl.text.trim(),
              newImage: _newImage,
              clearImage: _clearImage,
            ));
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
