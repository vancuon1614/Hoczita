import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/scanned_document.dart';
import '../services/scanned_document_service.dart';
import '../services/custom_flashcard_service.dart';

/// Tài liệu Toán giữ nguyên đề bài và có vùng viết lời giải riêng.
class MathDocumentScreen extends StatefulWidget {
  const MathDocumentScreen({super.key, required this.document});

  final ScannedDocument document;

  @override
  State<MathDocumentScreen> createState() => _MathDocumentScreenState();
}

class _MathDocumentScreenState extends State<MathDocumentScreen> {
  final _work = TextEditingController();
  String _savedWork = '';
  String? _imageUrl;
  bool _loading = true;
  bool _saving = false;
  bool _loadFailed = false;

  bool get _dirty => _work.text != _savedWork;

  @override
  void initState() {
    super.initState();
    _work.addListener(_refresh);
    _load();
    _loadImage();
  }

  void _refresh() => setState(() {});

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final work = await ScannedDocumentService.instance.getMathWork(
        widget.document,
      );
      if (!mounted) return;
      _savedWork = work;
      _work.text = work.isNotEmpty
          ? work
          : CustomFlashcardService.suggestMathAnswer(widget.document.rawText) ??
                work;
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadImage() async {
    final url = await ScannedDocumentService.instance.getSignedImageUrl(
      widget.document.imagePath,
    );
    if (mounted) setState(() => _imageUrl = url);
  }

  Future<void> _save() async {
    if (_saving || _loading || _loadFailed || !_dirty) return;
    final work = _work.text;
    setState(() => _saving = true);
    try {
      await ScannedDocumentService.instance.saveMathWork(widget.document, work);
      if (!mounted) return;
      setState(() => _savedWork = work);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu bài làm trên thiết bị.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa lưu được bài làm. Hãy thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _leave() async {
    if (_saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bài làm chưa lưu'),
        content: const Text(
          'Tiếp tục viết để lưu bài làm, hoặc bỏ thay đổi để thoát.',
        ),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tiếp tục viết'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bỏ thay đổi'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xoá tài liệu Toán?'),
        content: const Text('Bạn có chắc muốn xoá file này không?'),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Huỷ'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ScannedDocumentService.instance.deleteDocument(widget.document);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa xoá được tài liệu. Hãy thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _work.removeListener(_refresh);
    _work.dispose();
    super.dispose();
  }

  Widget _originalImage() {
    final path = widget.document.localImagePath;
    final local = path != null && File(path).existsSync();
    if (!local && _imageUrl == null) return const SizedBox.shrink();
    const failure = Padding(
      padding: EdgeInsets.all(16),
      child: Text('Chưa tải được ảnh gốc. Bạn có thể xem đề bài bên dưới.'),
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: const Text('Xem ảnh gốc'),
      children: [
        Semantics(
          label: 'Ảnh gốc của đề bài Toán',
          image: true,
          child: local
              ? Image.file(
                  File(path),
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => failure,
                )
              : CachedNetworkImage(
                  imageUrl: _imageUrl!,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  placeholder: (_, _) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, _, _) => failure,
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Tài liệu Toán'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.surface,
          iconTheme: const IconThemeData(color: AppColors.surface),
          actionsIconTheme: const IconThemeData(color: AppColors.surface),
          actions: [
            IconButton(
              tooltip: 'Xoá tài liệu',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.document.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Đọc đề, trình bày cách giải và lưu lại để ôn tập.',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                _originalImage(),
                const SizedBox(height: 24),
                const Text(
                  'Đề bài',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      left: BorderSide(color: AppColors.primary, width: 3),
                    ),
                  ),
                  child: SelectableText(
                    widget.document.rawText,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.6,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Bài làm của em',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ghi phép tính, cách giải và đáp số. Bài làm chỉ lưu trên thiết bị này.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Đang mở bài làm',
                  ),
                if (_loadFailed)
                  TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Chưa mở được bài làm. Thử lại'),
                  ),
                TextField(
                  key: const Key('math-document-work'),
                  controller: _work,
                  enabled: !_loading && !_loadFailed && !_saving,
                  minLines: 6,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.6,
                    color: AppColors.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Lời giải của em',
                    alignLabelWithHint: true,
                    hintText: 'Phép tính: …\nCách giải: …\nĐáp số: …',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('save-math-work'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.surface,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _dirty && !_saving && !_loading && !_loadFailed
                      ? _save
                      : null,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Đang lưu…' : 'Lưu bài làm'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
