import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/services/tts_service.dart';
import '../models/scanned_document.dart';
import '../services/scanned_document_service.dart';
import 'create_flashcards_from_doc_screen.dart';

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
  String? _signedUrl;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadSignedUrl();
  }

  @override
  void dispose() {
    TtsService.instance.stopAll();
    super.dispose();
  }

  Future<void> _loadSignedUrl() async {
    if (widget.document.imagePath != null) {
      final url = await ScannedDocumentService.instance
          .getSignedImageUrl(widget.document.imagePath);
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
        content: Text(
            'Bạn có chắc muốn xoá "${widget.document.title}" khỏi kho tài liệu không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xoá', style: TextStyle(color: Colors.white)),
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
          placeholder: (_, __) => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(
          doc.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Xoá tài liệu',
            icon: _isDeleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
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
                        onPressed: () =>
                            TtsService.instance.speakEnglish(doc.rawText),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    doc.rawText,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () {
                if (widget.onCreateFlashcards != null) {
                  widget.onCreateFlashcards!(doc);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CreateFlashcardsFromDocScreen(document: doc),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.style_rounded),
              label: const Text('Tạo Flashcard & Chơi Game từ tài liệu này'),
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
