import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/services/chat_service.dart';
import '../services/scanned_document_service.dart';
import 'scanned_documents_screen.dart';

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
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final firstLine = text.split('\n').first.trim();
    final titleCtrl = TextEditingController(
      text: firstLine.length > 36 ? firstLine.substring(0, 36) : firstLine,
    );
    String selectedSubject = 'Tiếng Anh';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Lưu vào Kho Tài Liệu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tiêu đề tài liệu',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedSubject,
                decoration: const InputDecoration(
                  labelText: 'Môn học',
                  border: OutlineInputBorder(),
                ),
                items: const ['Tiếng Anh', 'Toán học', 'Khoa học', 'Khác']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedSubject = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Huỷ'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final title = titleCtrl.text.trim().isEmpty
        ? 'Tài liệu quét'
        : titleCtrl.text.trim();

    await ScannedDocumentService.instance.saveDocument(
      title: title,
      subject: selectedSubject,
      rawText: text,
      imageFile: _selectedImage,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã lưu tài liệu vào Kho (+15 XP)!'),
        backgroundColor: Color(0xFF0047AB),
      ),
    );
  }

  File? _selectedImage;
  bool _isScanning = false;
  bool _isAnalyzingAi = false;
  String? _aiReply;

  @override
  void dispose() {
    _textRecognizer.close();
    _textController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  Future<void> _pickAndScan(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      if (picked == null) return;

      setState(() {
        _selectedImage = File(picked.path);
        _isScanning = true;
        _aiReply = null;
      });

      final inputImage = InputImage.fromFilePath(picked.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (!mounted) return;
      final extracted = recognizedText.text.trim();
      setState(() {
        _textController.text = extracted;
        _isScanning = false;
      });

      if (extracted.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không nhận diện được chữ trong ảnh. Hãy thử ảnh rõ nét hơn nhé!'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi quét OCR: $e')),
      );
    }
  }

  Future<void> _speakExtractedText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    await TtsService.instance.speakEnglish(text);
  }

  Future<void> _analyzeWithAi() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isAnalyzingAi = true;
      _aiReply = null;
    });

    try {
      final reply = await _chatService.sendMessage(
        message: '$text dịch sang tiếng Việt',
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép văn bản OCR')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _textController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Quét Tài Liệu Học Tập (OCR)',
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
            icon: const Icon(Icons.folder_copy_rounded, color: Color(0xFF0047AB)),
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
                              'Nhận diện chữ tự động bằng ML Kit OCR, nghe phát âm và dịch nghĩa ngay.',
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
                          onPressed: _isScanning ? null : () => _pickAndScan(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: Text(
                            'Chụp ảnh',
                            style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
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
                          onPressed: _isScanning ? null : () => _pickAndScan(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_rounded, size: 18),
                          label: Text(
                            'Chọn ảnh',
                            style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white, width: 1.3),
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                      onPressed: hasText ? _saveToLibrary : null,
                      icon: const Icon(Icons.bookmark_add_rounded, size: 19),
                      label: Text(
                        'Lưu vào Kho Tài Liệu (+15 XP)',
                        style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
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

            const SizedBox(height: 18),

            // 2. Ảnh đã chọn (nếu có)
            if (_selectedImage != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  _selectedImage!,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Văn bản nhận diện được',
                        style: GoogleFonts.baloo2(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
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
                    controller: _textController,
                    maxLines: 5,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Văn bản sau khi quét sẽ hiển thị tại đây. Bạn có thể chỉnh sửa trước khi dịch hoặc nghe đọc...',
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
                          onPressed: hasText ? _speakExtractedText : null,
                          icon: const Icon(Icons.volume_up_rounded, size: 19),
                          label: Text(
                            'Nghe phát âm',
                            style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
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
                        child: ElevatedButton.icon(
                          onPressed: (hasText && !_isAnalyzingAi) ? _analyzeWithAi : null,
                          icon: _isAnalyzingAi
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome_rounded, size: 19),
                          label: Text(
                            _isAnalyzingAi ? 'Đang dịch...' : 'Dịch với AI',
                            style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0047AB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                      onPressed: hasText ? _saveToLibrary : null,
                      icon: const Icon(Icons.bookmark_add_rounded, size: 19),
                      label: Text(
                        'Lưu vào Kho Tài Liệu (+15 XP)',
                        style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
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
                        Text(
                          'Kết quả dịch & giải thích từ AI',
                          style: GoogleFonts.baloo2(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF065F46),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _aiReply!,
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        color: const Color(0xFF064E3B),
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
