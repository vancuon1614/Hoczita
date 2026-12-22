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
import 'widgets/custom_flashcard_image.dart';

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
  final bool _dueOnly = false;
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

  String? _signedUrl;
  bool _isDeleting = false;
  List<CustomFlashcard> _savedCards = [];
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
    await _loadSavedCards();
  }

  Widget _buildCardThumbnail(CustomFlashcard card) {
    if ((card.localImagePath?.trim().isEmpty ?? true) &&
        (card.imagePath?.trim().isEmpty ?? true)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: CustomFlashcardImage(key: ValueKey(card.id), card: card),
    );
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
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          doc.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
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
      body: Column(
        children: [
          Expanded(
            child: _isLoadingCards
                ? const Center(child: CircularProgressIndicator())
                : visibleCards.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildImagePreview(),
                          if (_dueOnly && _savedCards.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text('Không có thẻ cần ôn hôm nay.'),
                            )
                          else
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text(
                                'Chưa có Flashcard nào trong tài liệu này.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    itemCount: visibleCards.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final card = visibleCards[index];
                      final isBusy = _reviewingCardIds.contains(card.id);
                      return Container(
                        key: ValueKey('saved-flashcard-${card.id}'),
                        padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0D002D77),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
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
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: Color(0xFF1A1B22),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Nghe từ này',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.volume_up_rounded,
                                    size: 20,
                                    color: Color(0xFF0047AB),
                                  ),
                                  onPressed: () => doc.subject == 'Tiếng Anh'
                                      ? TtsService.instance.speakEnglish(
                                          card.word,
                                        )
                                      : TtsService.instance.speakVietnamese(
                                          card.word,
                                        ),
                                ),
                                IconButton(
                                  tooltip: 'Chỉnh sửa thẻ',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                    color: Color(0xFF475569),
                                  ),
                                  onPressed: isBusy
                                      ? null
                                      : () => _editCard(card),
                                ),
                                IconButton(
                                  tooltip: 'Xóa thẻ',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: Color(0xFFDC2626),
                                  ),
                                  onPressed: isBusy
                                      ? null
                                      : () => _deleteCard(card),
                                ),
                              ],
                            ),
                            _buildCardThumbnail(card),
                            Padding(
                              padding: const EdgeInsets.only(top: 2, bottom: 10),
                              child: Text(
                                card.masteryLabel,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                OutlinedButton(
                                  onPressed: isBusy
                                      ? null
                                      : () => _reviewCard(card, false),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF1A1B22),
                                    side: const BorderSide(
                                      color: Color(0xFFDDE2EB),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: const Text(
                                    'Cần ôn lại',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                FilledButton(
                                  onPressed: (isBusy || card.isUnmastered)
                                      ? null
                                      : () => _reviewCard(card, true),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0047AB),
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: const Color(
                                      0xFFE2E8F0,
                                    ),
                                    disabledForegroundColor: const Color(
                                      0xFF94A3B8,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: const Text(
                                    'Đã thuộc',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (card.note.isNotEmpty) ...[
                              const SizedBox(height: 8),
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
                      );
                    },
                  ),
          ),
          // Thanh nút cố định dưới đáy
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_savedCards.isNotEmpty) ...[
                    FilledButton.icon(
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
                      icon: const Icon(Icons.sports_esports_rounded, size: 20),
                      label: Text(
                        'Ôn lại ${_savedCards.length} Flashcard này',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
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
                    icon: const Icon(Icons.library_add_outlined, size: 20),
                    label: const Text(
                      'Tạo thêm thẻ Flashcard',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFE8F0FE),
                      foregroundColor: const Color(0xFF0047AB),
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
