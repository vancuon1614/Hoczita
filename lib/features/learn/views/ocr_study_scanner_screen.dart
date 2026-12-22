import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/providers/chat_context_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/services/chat_service.dart';
import '../services/ocr_preprocessor.dart';
import '../services/scanned_document_service.dart';
import 'scanned_documents_screen.dart';
import 'create_flashcards_from_doc_screen.dart';
import 'ocr_image_options_screen.dart';
import 'math_document_screen.dart';

/// Màn hình Quét Tài Liệu Học Tập (OCR) kết nối với TTS và Trợ lý AI.
class OcrStudyScannerScreen extends StatefulWidget {
  const OcrStudyScannerScreen({super.key});

  @override
  State<OcrStudyScannerScreen> createState() => _OcrStudyScannerScreenState();
}

class _OcrStudyScannerScreenState extends State<OcrStudyScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );
  final TextEditingController _textController = TextEditingController();
  final ChatService _chatService = ChatService.instance;

  Future<void> _saveToLibrary() async {
    if (!_canUseDocument) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final firstLine = text.split('\n').first.trim();
      final initialTitle = firstLine.length > 36
          ? firstLine.substring(0, 36)
          : firstLine;

      final result = await showDialog<({String title, String subject})>(
        context: context,
        builder: (_) =>
            _SaveDocumentDialog(initialTitle: initialTitle, subject: _subject!),
      );
      if (result == null || !mounted) return;

      final savedDoc = await ScannedDocumentService.instance.saveDocument(
        title: result.title,
        subject: result.subject,
        rawText: text,
        imageFile: _selectedImage,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF002D77),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              const Expanded(
                child: Text(
                  'Đã lưu tài liệu vào Kho (+15 XP)!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0047AB),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  if (!mounted) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => savedDoc.isMath
                          ? MathDocumentScreen(document: savedDoc)
                          : CreateFlashcardsFromDocScreen(document: savedDoc),
                    ),
                  );
                },
                child: Text(
                  savedDoc.isMath ? 'Làm bài Toán' : 'Tạo Flashcard',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0047AB),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } on DuplicateDocumentTitleException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa thể lưu tài liệu. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  File? _selectedImage;
  bool _isScanning = false;
  String? _subject;
  bool _hasScanResult = false;
  bool _isSaving = false;
  bool _isAnalyzingAi = false;
  String? _aiReply;

  bool get _canChooseSubject =>
      _hasScanResult &&
      _textController.text.trim().isNotEmpty &&
      !_isScanning &&
      !_isAnalyzingAi &&
      !_isSaving;

  bool get _canUseDocument => _canChooseSubject && _subject != null;

  @override
  void dispose() {
    _textRecognizer.close();
    _textController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    if (_isScanning || _isAnalyzingAi || _isSaving) return;
    setState(() => _isScanning = true);
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;

      final originalFile = File(picked.path);
      final options = await Navigator.push<OcrImageOptions>(
        context,
        MaterialPageRoute(
          builder: (_) => OcrImageOptionsScreen(image: originalFile),
        ),
      );
      if (options == null || !mounted) return;
      setState(() {
        _selectedImage = originalFile;
        _isScanning = true;
        _aiReply = null;
        _subject = null;
        _hasScanResult = false;
        _textController.clear();
      });

      final scanFile = await OcrPreprocessor.preprocessForOcr(
        originalFile,
        rotateDegrees: options.rotation,
        crop: options.crop,
        grayscale: options.enhance,
        contrast: options.enhance ? 1.25 : 1.0,
      );

      late final RecognizedText recognizedText;
      try {
        final inputImage = InputImage.fromFilePath(scanFile.path);
        recognizedText = await _textRecognizer.processImage(inputImage);
      } finally {
        if (scanFile.path != originalFile.path) {
          try {
            if (await scanFile.exists()) await scanFile.delete();
            await scanFile.parent.delete();
          } catch (_) {}
        }
      }

      if (!mounted) return;
      final extracted = recognizedText.text.trim();
      setState(() {
        _textController.text = extracted;
        _hasScanResult = extracted.isNotEmpty;
        _isScanning = false;
      });

      if (extracted.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không nhận diện được chữ trong ảnh. Hãy thử ảnh rõ nét hơn nhé!',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi quét tài liệu: $e')));
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _speakExtractedText() async {
    if (!_canUseDocument) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    if (_subject == 'Tiếng Anh') {
      await TtsService.instance.speakEnglish(text);
    } else {
      await TtsService.instance.speakVietnamese(text);
    }
  }

  Future<void> _analyzeWithAi() async {
    if (!_canUseDocument) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isAnalyzingAi = true;
      _aiReply = null;
    });

    try {
      final reply = await _chatService.sendMessage(
        message: switch (_subject) {
          'Tiếng Anh' => '$text\nDịch sang tiếng Việt và giải thích từ vựng.',
          'Toán học' =>
            'Hướng dẫn từng bước bài toán sau bằng tiếng Việt, giữ nguyên số và ký hiệu:\n$text',
          _ =>
            'Giải thích ngắn gọn nội dung môn $_subject bằng tiếng Việt, giữ nguyên thuật ngữ:\n$text',
        },
        context: ChatContext(screenName: 'OCR', data: {'subject': _subject}),
      );
      if (!mounted) return;
      setState(() {
        _aiReply = reply.text;
        _isAnalyzingAi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiReply = 'Không thể kết nối trợ lý AI lúc này: $e';
        _isAnalyzingAi = false;
      });
    }
  }

  void _copyText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã sao chép văn bản đã quét')));
  }

  @override
  Widget build(BuildContext context) {
    final hasText =
        _textController.text.trim().isNotEmpty && !_isScanning && !_isSaving;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Quét Tài Liệu Học Tập',
          style: GoogleFonts.baloo2(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Kho tài liệu đã lưu',
            icon: const Icon(
              Icons.folder_copy_rounded,
              color: Color(0xFF0047AB),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ScannedDocumentsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hướng dẫn & Nút chọn nguồn ảnh
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0047AB), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0047AB).withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.document_scanner_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chụp sách, vở hoặc bài tập',
                              style: GoogleFonts.baloo2(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Quét ảnh, kiểm tra văn bản rồi chọn Toán học hoặc Tiếng Anh để học.',
                              style: GoogleFonts.baloo2(
                                fontSize: 12.5,
                                color: Colors.white.withValues(alpha: 0.9),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed:
                              (_isScanning || _isAnalyzingAi || _isSaving)
                              ? null
                              : () => _pickAndScan(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: Text(
                            'Chụp ảnh',
                            style: GoogleFonts.baloo2(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF0047AB),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              (_isScanning || _isAnalyzingAi || _isSaving)
                              ? null
                              : () => _pickAndScan(ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library_rounded,
                            size: 18,
                          ),
                          label: Text(
                            'Chọn ảnh',
                            style: GoogleFonts.baloo2(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                              color: Colors.white,
                              width: 1.3,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              key: ValueKey((_selectedImage?.path, _hasScanResult)),
              initialValue: _subject,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Hãy chọn tài liệu phù hợp',
              ),
              hint: const Text('Toán học hoặc Tiếng Anh'),
              disabledHint: const Text('Quét ảnh trước khi chọn môn'),
              items: const ['Tiếng Anh', 'Toán học']
                  .map(
                    (subject) =>
                        DropdownMenuItem(value: subject, child: Text(subject)),
                  )
                  .toList(),
              onChanged: !_canChooseSubject
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          _subject = value;
                          _aiReply = null;
                        });
                      }
                    },
            ),
            const SizedBox(height: 16),

            // 2. Ảnh đã chọn (nếu có)
            if (_selectedImage != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  _selectedImage!,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 170,
                    color: const Color(0xFFEFF6FF),
                    alignment: Alignment.center,
                    child: const Text('Không thể hiển thị ảnh đã chọn'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 3. Trạng thái đang quét
            if (_isScanning)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 10),
                      Text('Đang nhận diện văn bản từ ảnh...'),
                    ],
                  ),
                ),
              ),

            // 4. Kết quả văn bản OCR (cho phép chỉnh sửa)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Văn bản nhận diện được',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.baloo2(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (hasText)
                        IconButton(
                          onPressed: _copyText,
                          icon: const Icon(Icons.copy_rounded, size: 20),
                          tooltip: 'Sao chép',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    enabled: !_isScanning && !_isAnalyzingAi && !_isSaving,
                    controller: _textController,
                    maxLines: 5,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          'Văn bản sau khi quét sẽ hiển thị tại đây. Bạn có thể chỉnh sửa trước khi dịch hoặc nghe đọc...',
                      hintStyle: GoogleFonts.baloo2(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _canUseDocument
                              ? _speakExtractedText
                              : null,
                          icon: const Icon(Icons.volume_up_rounded, size: 19),
                          label: Text(
                            _subject == 'Toán học'
                                ? 'Nghe đề bài'
                                : 'Nghe phát âm',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0047AB),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _canUseDocument ? _analyzeWithAi : null,
                          icon: _isAnalyzingAi
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 19,
                                ),
                          label: Text(
                            _isAnalyzingAi
                                ? 'Đang xử lý...'
                                : (_subject == 'Tiếng Anh'
                                      ? 'Dịch với AI'
                                      : 'Giải thích với AI'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0047AB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _canUseDocument ? _saveToLibrary : null,
                      icon: const Icon(Icons.bookmark_add_rounded, size: 19),
                      label: Text(
                        'Lưu vào Kho Tài Liệu (+15 XP)',
                        style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        disabledForegroundColor: const Color(0xFF64748B),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 5. Kết quả phân tích / dịch từ AI
            if (_aiReply != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.smart_toy_rounded,
                          color: Color(0xFF0047AB),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kết quả hỗ trợ từ AI',
                            style: GoogleFonts.baloo2(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF002D77),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _aiReply!,
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        color: const Color(0xFF1E3A8A),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SaveDocumentDialog extends StatefulWidget {
  final String initialTitle;
  final String subject;

  const _SaveDocumentDialog({
    required this.initialTitle,
    required this.subject,
  });

  @override
  State<_SaveDocumentDialog> createState() => _SaveDocumentDialogState();
}

class _SaveDocumentDialogState extends State<_SaveDocumentDialog> {
  late final TextEditingController _titleCtrl;
  late String _selectedSubject;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _selectedSubject = widget.subject;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lưu vào Kho Tài Liệu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề tài liệu',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedSubject,
              decoration: const InputDecoration(
                labelText: 'Môn học',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Tiếng Anh',
                'Tiếng Việt',
                'Toán học',
                'Khoa học',
                'Khác',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedSubject = v);
              },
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
          onPressed: () {
            final trimmed = _titleCtrl.text.trim();
            Navigator.pop(context, (
              title: trimmed.isEmpty ? 'Tài liệu quét' : trimmed,
              subject: _selectedSubject,
            ));
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
