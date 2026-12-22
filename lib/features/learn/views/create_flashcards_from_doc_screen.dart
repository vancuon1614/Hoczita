import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/scanned_document.dart';
import '../services/custom_flashcard_service.dart';
import '../../game/views/custom_ocr_game_hub_screen.dart';
import 'math_document_screen.dart';

class CreateFlashcardsFromDocScreen extends StatefulWidget {
  final ScannedDocument document;

  const CreateFlashcardsFromDocScreen({super.key, required this.document});

  @override
  State<CreateFlashcardsFromDocScreen> createState() =>
      _CreateFlashcardsFromDocScreenState();
}

class _CreateFlashcardsFromDocScreenState
    extends State<CreateFlashcardsFromDocScreen> {
  late List<String> _candidates;
  final Set<String> _selected = {};
  final Set<String> _existingWordsLower = {};
  final Map<String, TextEditingController> _meaningCtrls = {};
  final Map<String, TextEditingController> _noteCtrls = {};
  final Map<String, TextEditingController> _exampleCtrls = {};
  final Map<String, File> _wordImages = {};
  final ImagePicker _picker = ImagePicker();
  bool _isTranslating = false;
  bool _isSaving = false;
  bool get _isEnglish => widget.document.subject == 'Tiếng Anh';

  @override
  void initState() {
    super.initState();
    if (widget.document.isMath) {
      _candidates = [];
      return;
    }
    _candidates = CustomFlashcardService.instance.extractCandidateWords(
      widget.document.rawText,
      subject: widget.document.subject,
    );
    // Chọn mặc định tối đa 8 từ đầu tiên để tiện thao tác
    for (final w in _candidates.take(8)) {
      _selected.add(w);
      _meaningCtrls[w] = TextEditingController();
      _noteCtrls[w] = TextEditingController();
      _exampleCtrls[w] = TextEditingController();
    }
    _loadExistingWords();
  }

  Future<void> _loadExistingWords() async {
    final existing = await CustomFlashcardService.instance
        .getFlashcardsByDocument(widget.document.id);
    if (!mounted || existing.isEmpty) return;
    setState(() {
      for (final c in existing) {
        final lower = c.word.trim().toLowerCase();
        _existingWordsLower.add(lower);
        _selected.removeWhere((w) => w.trim().toLowerCase() == lower);
      }
    });
  }

  Future<void> _pickImageForWord(String word) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1024,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _wordImages[word] = File(picked.path);
    });
  }

  @override
  void dispose() {
    for (final c in _meaningCtrls.values) {
      c.dispose();
    }
    for (final c in _noteCtrls.values) {
      c.dispose();
    }
    for (final c in _exampleCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _showAddCustomWordDialog() async {
    final result =
        await showDialog<
          ({
            String word,
            String meaning,
            String note,
            String example,
            File? image,
          })
        >(
          context: context,
          builder: (_) => _AddCustomWordDialog(
            isEnglish: _isEnglish,
            picker: _picker,
            existingWordsLower: _existingWordsLower,
            candidateWordsLower: _candidates
                .map((w) => w.trim().toLowerCase())
                .toSet(),
          ),
        );

    if (result == null || !mounted || result.word.isEmpty) return;

    setState(() {
      _candidates.insert(0, result.word);
      _selected.add(result.word);
      _meaningCtrls[result.word] = TextEditingController(text: result.meaning);
      _noteCtrls[result.word] = TextEditingController(text: result.note);
      _exampleCtrls[result.word] = TextEditingController(text: result.example);
      if (result.image != null) {
        _wordImages[result.word] = result.image!;
      }
    });
  }

  Future<void> _autoTranslateSelected() async {
    if (!_isEnglish || _selected.isEmpty) return;
    setState(() => _isTranslating = true);
    for (final word in _selected) {
      _meaningCtrls.putIfAbsent(word, () => TextEditingController());
      if (_meaningCtrls[word]!.text.trim().isEmpty) {
        final meaning = await CustomFlashcardService.instance.translateWordToVi(
          word,
        );
        if (mounted) {
          _meaningCtrls[word]!.text = meaning;
        }
      }
    }
    if (mounted) {
      setState(() => _isTranslating = false);
    }
  }

  Future<void> _saveAndPlay() async {
    if (_isSaving || _isTranslating) return;
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 từ vựng.')),
      );
      return;
    }

    if (!_isEnglish &&
        _selected.any(
          (word) => _meaningCtrls[word]?.text.trim().isEmpty ?? true,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hãy nhập lời giải hoặc giải thích cho từng nội dung đã chọn.',
          ),
        ),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final map = <String, String>{};
      final notesMap = <String, String>{};
      final examplesMap = <String, String>{};
      for (final w in _selected) {
        final ctrl = _meaningCtrls[w];
        var m = ctrl?.text.trim() ?? '';
        if (m.isEmpty && _isEnglish) {
          m = await CustomFlashcardService.instance.translateWordToVi(w);
        }
        map[w] = m;
        notesMap[w] = _noteCtrls[w]?.text.trim() ?? '';
        examplesMap[w] = _exampleCtrls[w]?.text.trim() ?? '';
      }

      final savedCards = await CustomFlashcardService.instance.saveFlashcards(
        documentId: widget.document.id,
        wordMeanings: map,
        wordNotes: notesMap,
        wordExamples: examplesMap,
        wordImages: _wordImages,
      );

      if (!mounted) return;
      if (savedCards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Các từ đã chọn đều đã tồn tại trong bộ thẻ của tài liệu này.',
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã tạo ${savedCards.length} Flashcard (+10 XP)!'),
          backgroundColor: const Color(0xFF0047AB),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CustomOcrGameHubScreen(
            documentTitle: widget.document.title,
            cards: savedCards,
            subject: widget.document.subject,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể lưu Flashcard: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.document.isMath) {
      return MathDocumentScreen(document: widget.document);
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Tạo Flashcard từ tài liệu',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isEnglish)
            TextButton.icon(
              onPressed: _isTranslating ? null : _autoTranslateSelected,
              icon: _isTranslating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.translate_rounded, color: Colors.white),
              label: const Text(
                'Dịch nghĩa',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _candidates.isEmpty
                        ? 'Chưa có nội dung từ "${widget.document.title}". Hãy thêm nội dung muốn học.'
                        : 'Đã tách ${_candidates.length} nội dung từ "${widget.document.title}" (${_selected.length} đã chọn):',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0047AB),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: (_isSaving || _isTranslating)
                      ? null
                      : _showAddCustomWordDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(_isEnglish ? 'Thêm từ' : 'Thêm nội dung'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0047AB),
                    side: const BorderSide(color: Color(0xFF0047AB)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _candidates.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _isEnglish
                            ? 'Chưa tách được từ tiếng Anh từ tài liệu này.\nBạn có thể bấm "Thêm từ" để nhập từ và nghĩa.'
                            : 'Chưa tách được nội dung. Bạn có thể thêm nội dung và lời giải hoặc giải thích.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _candidates.length,
                    itemBuilder: (context, index) {
                      final word = _candidates[index];
                      final isAlreadySaved = _existingWordsLower.contains(
                        word.trim().toLowerCase(),
                      );
                      final isChecked =
                          !isAlreadySaved && _selected.contains(word);
                      final ctrl = _meaningCtrls.putIfAbsent(
                        word,
                        () => TextEditingController(),
                      );
                      final noteCtrl = _noteCtrls.putIfAbsent(
                        word,
                        () => TextEditingController(),
                      );
                      final exampleCtrl = _exampleCtrls.putIfAbsent(
                        word,
                        () => TextEditingController(),
                      );
                      final attachedImg = _wordImages[word];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              CheckboxListTile(
                                value: isAlreadySaved ? true : isChecked,
                                activeColor: isAlreadySaved
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF0047AB),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        word,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: isAlreadySaved
                                              ? const Color(0xFF64748B)
                                              : const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    if (isAlreadySaved)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE2E8F0),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: const Text(
                                          'Đã lưu',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                onChanged:
                                    (isAlreadySaved ||
                                        _isSaving ||
                                        _isTranslating)
                                    ? null
                                    : (val) {
                                        setState(() {
                                          if (val == true) {
                                            _selected.add(word);
                                          } else {
                                            _selected.remove(word);
                                          }
                                        });
                                      },
                              ),
                              if (isChecked)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    12,
                                  ),
                                  child: Column(
                                    children: [
                                      TextField(
                                        controller: ctrl,
                                        decoration: InputDecoration(
                                          labelText: _isEnglish
                                              ? 'Nghĩa tiếng Việt'
                                              : 'Lời giải / Giải thích',
                                          hintText: _isEnglish
                                              ? 'Nhập nghĩa hoặc bấm "Dịch nghĩa" ở trên'
                                              : 'Nhập lời giải hoặc giải thích nội dung',
                                          helperText: _isEnglish
                                              ? null
                                              : 'Bắt buộc trước khi tạo thẻ',
                                          isDense: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: noteCtrl,
                                        maxLines: 2,
                                        minLines: 1,
                                        decoration: InputDecoration(
                                          labelText:
                                              'Ghi chú / Text thêm (tuỳ chọn)',
                                          hintText:
                                              'Mẹo nhớ, từ loại, ngữ cảnh...',
                                          isDense: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: exampleCtrl,
                                        maxLines: 2,
                                        minLines: 1,
                                        decoration: InputDecoration(
                                          labelText: 'Câu ví dụ (tuỳ chọn)',
                                          hintText:
                                              'Nhập câu ví dụ minh họa cho từ này',
                                          isDense: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _pickImageForWord(word),
                                              icon: const Icon(
                                                Icons
                                                    .add_photo_alternate_outlined,
                                                size: 18,
                                              ),
                                              label: Text(
                                                attachedImg == null
                                                    ? 'Thêm ảnh cho thẻ'
                                                    : 'Đổi ảnh thẻ',
                                              ),
                                            ),
                                          ),
                                          if (attachedImg != null) ...[
                                            const SizedBox(width: 8),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.file(
                                                attachedImg,
                                                width: 44,
                                                height: 44,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Bỏ ảnh',
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                                color: Color(0xFF64748B),
                                              ),
                                              onPressed: () => setState(
                                                () => _wordImages.remove(word),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_isSaving || _selected.isEmpty)
                      ? null
                      : _saveAndPlay,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sports_esports_rounded),
                  label: Text(
                    _isSaving
                        ? 'Đang lưu...'
                        : 'Lưu ${_selected.length} thẻ & Chơi Game (+10 XP)',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0047AB),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    disabledForegroundColor: const Color(0xFF64748B),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddCustomWordDialog extends StatefulWidget {
  final bool isEnglish;
  final ImagePicker picker;
  final Set<String> existingWordsLower;
  final Set<String> candidateWordsLower;

  const _AddCustomWordDialog({
    required this.isEnglish,
    required this.picker,
    required this.existingWordsLower,
    required this.candidateWordsLower,
  });

  @override
  State<_AddCustomWordDialog> createState() => _AddCustomWordDialogState();
}

class _AddCustomWordDialogState extends State<_AddCustomWordDialog> {
  final _wordCtrl = TextEditingController();
  final _meaningCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _exampleCtrl = TextEditingController();
  File? _pickedImage;
  String? _errorText;

  @override
  void dispose() {
    _wordCtrl.dispose();
    _meaningCtrl.dispose();
    _noteCtrl.dispose();
    _exampleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEnglish ? 'Thêm từ muốn học' : 'Thêm nội dung muốn học',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _wordCtrl,
              autofocus: true,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? 'Từ muốn học *'
                    : 'Nội dung muốn học *',
                hintText: widget.isEnglish
                    ? 'Ví dụ: Resilient'
                    : 'Ví dụ: 2 × 3 = ?',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _meaningCtrl,
              decoration: InputDecoration(
                labelText: widget.isEnglish
                    ? 'Nghĩa tiếng Việt'
                    : 'Lời giải / Giải thích',
                hintText: widget.isEnglish
                    ? 'Để trống để dịch tự động'
                    : 'Nhập trước khi lưu bộ thẻ',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Ghi chú / Text thêm (tuỳ chọn)',
                hintText: 'Mẹo nhớ, từ loại, ngữ cảnh...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _exampleCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Câu ví dụ (tuỳ chọn)',
                hintText: 'Ví dụ: Children are very resilient.',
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
                        setState(() => _pickedImage = File(picked.path));
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _pickedImage == null
                          ? 'Thêm ảnh minh họa'
                          : 'Đổi ảnh minh họa',
                    ),
                  ),
                ),
                if (_pickedImage != null) ...[
                  const SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      _pickedImage!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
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
            final candidate = _wordCtrl.text.trim();
            if (candidate.isEmpty) {
              setState(() => _errorText = 'Vui lòng nhập từ muốn học');
              return;
            }
            final lower = candidate.toLowerCase();
            if (widget.existingWordsLower.contains(lower)) {
              setState(
                () => _errorText = 'Từ này đã được lưu trong bộ thẻ rồi',
              );
              return;
            }
            if (widget.candidateWordsLower.contains(lower)) {
              setState(
                () => _errorText = 'Từ này đã có sẵn trong danh sách bên dưới',
              );
              return;
            }
            Navigator.pop(context, (
              word: candidate,
              meaning: _meaningCtrl.text.trim(),
              note: _noteCtrl.text.trim(),
              example: _exampleCtrl.text.trim(),
              image: _pickedImage,
            ));
          },
          child: const Text('Thêm'),
        ),
      ],
    );
  }
}
