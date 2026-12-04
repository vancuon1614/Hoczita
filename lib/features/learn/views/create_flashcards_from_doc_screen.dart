import 'package:flutter/material.dart';
import '../models/scanned_document.dart';
import '../services/custom_flashcard_service.dart';
import '../../game/views/custom_ocr_game_hub_screen.dart';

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
  final Map<String, TextEditingController> _meaningCtrls = {};
  bool _isTranslating = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _candidates = CustomFlashcardService.instance
        .extractCandidateWords(widget.document.rawText);
    // Chọn mặc định tối đa 8 từ đầu tiên để tiện thao tác
    for (final w in _candidates.take(8)) {
      _selected.add(w);
      _meaningCtrls[w] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (final c in _meaningCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _autoTranslateSelected() async {
    if (_selected.isEmpty) return;
    setState(() => _isTranslating = true);
    for (final word in _selected) {
      _meaningCtrls.putIfAbsent(word, () => TextEditingController());
      if (_meaningCtrls[word]!.text.trim().isEmpty) {
        final meaning =
            await CustomFlashcardService.instance.translateWordToVi(word);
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
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 từ vựng.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    final map = <String, String>{};
    for (final w in _selected) {
      final ctrl = _meaningCtrls[w];
      var m = ctrl?.text.trim() ?? '';
      if (m.isEmpty) {
        m = await CustomFlashcardService.instance.translateWordToVi(w);
      }
      map[w] = m;
    }

    final savedCards = await CustomFlashcardService.instance.saveFlashcards(
      documentId: widget.document.id,
      wordMeanings: map,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Tạo Flashcard từ OCR'),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _isTranslating ? null : _autoTranslateSelected,
            icon: _isTranslating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.translate_rounded, color: Colors.white),
            label: const Text('Dịch nghĩa',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: _candidates.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Không tìm thấy từ vựng tiếng Anh phù hợp trong tài liệu này.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  color: Colors.blue.shade50,
                  child: Text(
                    'Đã tách ${_candidates.length} từ từ "${widget.document.title}". Tick chọn các từ bạn muốn học (${_selected.length} đã chọn):',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0047AB),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _candidates.length,
                    itemBuilder: (context, index) {
                      final word = _candidates[index];
                      final isChecked = _selected.contains(word);
                      final ctrl = _meaningCtrls.putIfAbsent(
                          word, () => TextEditingController());

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          child: Column(
                            children: [
                              CheckboxListTile(
                                value: isChecked,
                                activeColor: const Color(0xFF0047AB),
                                title: Text(
                                  word,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                onChanged: (val) {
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
                                      16, 0, 16, 10),
                                  child: TextField(
                                    controller: ctrl,
                                    decoration: InputDecoration(
                                      labelText: 'Nghĩa tiếng Việt',
                                      hintText:
                                          'Nhập nghĩa hoặc bấm "Dịch nghĩa" ở trên',
                                      isDense: true,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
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
                        onPressed: _isSaving ? null : _saveAndPlay,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.sports_esports_rounded),
                        label: Text(
                          _isSaving
                              ? 'Đang lưu...'
                              : 'Lưu ${_selected.length} từ & Chơi Game (+10 XP)',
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
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
