import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/xp_service.dart';
import '../../learn/models/custom_flashcard.dart';

class CustomOcrGameHubScreen extends StatelessWidget {
  final String documentTitle;
  final List<CustomFlashcard> cards;

  const CustomOcrGameHubScreen({
    super.key,
    required this.documentTitle,
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text('Game từ: $documentTitle'),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bộ từ gồm ${cards.length} từ vựng từ tài liệu "$documentTitle". Chọn 1 trò chơi để ôn luyện và nhận +20 XP!',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF0047AB),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _GameOptionCard(
            icon: Icons.flash_on_rounded,
            color: const Color(0xFF2563EB),
            title: '1. Flashcard Speed Run',
            subtitle: 'Lật thẻ nhanh, nghe phát âm và ghi nhớ nghĩa',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _OcrFlashcardSpeedRunScreen(cards: cards),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GameOptionCard(
            icon: Icons.grid_view_rounded,
            color: const Color(0xFF7C3AED),
            title: '2. Memory Match',
            subtitle: 'Ghép cặp từ tiếng Anh với nghĩa tiếng Việt tương ứng',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _OcrMemoryMatchScreen(cards: cards),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GameOptionCard(
            icon: Icons.abc_rounded,
            color: const Color(0xFFD97706),
            title: '3. Word Scramble',
            subtitle: 'Sắp xếp các chữ cái bị xáo trộn thành từ đúng',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _OcrWordScrambleScreen(cards: cards),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameOptionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _GameOptionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.play_arrow_rounded, size: 28),
        onTap: onTap,
      ),
    );
  }
}

class _OcrFlashcardSpeedRunScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  const _OcrFlashcardSpeedRunScreen({required this.cards});

  @override
  State<_OcrFlashcardSpeedRunScreen> createState() =>
      _OcrFlashcardSpeedRunScreenState();
}

class _OcrFlashcardSpeedRunScreenState
    extends State<_OcrFlashcardSpeedRunScreen> {
  int _index = 0;
  bool _showMeaning = false;

  Future<void> _next() async {
    if (_index + 1 < widget.cards.length) {
      setState(() {
        _index++;
        _showMeaning = false;
      });
    } else {
      await XpService.instance.addXp(20, reason: 'ocr_flashcard_speed_run');
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hoàn thành! 🎉'),
          content: const Text('Bạn đã ôn xong toàn bộ bộ thẻ và nhận +20 XP!'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tuyệt vời'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Flashcard (${_index + 1}/${widget.cards.length})'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => setState(() => _showMeaning = !_showMeaning),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
                  height: 260,
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _showMeaning ? card.meaning : card.word,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: _showMeaning
                              ? const Color(0xFF0047AB)
                              : const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _showMeaning ? 'Nhấn để xem từ' : 'Nhấn để xem nghĩa',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => TtsService.instance.speakEnglish(card.word),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Nghe'),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: _next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(_index + 1 < widget.cards.length
                      ? 'Thẻ tiếp'
                      : 'Hoàn thành'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OcrMemoryMatchScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  const _OcrMemoryMatchScreen({required this.cards});

  @override
  State<_OcrMemoryMatchScreen> createState() => _OcrMemoryMatchScreenState();
}

class _OcrMemoryMatchScreenState extends State<_OcrMemoryMatchScreen> {
  late List<CustomFlashcard> _roundCards;
  String? _selectedWord;
  final Set<String> _matchedWords = {};

  @override
  void initState() {
    super.initState();
    _roundCards = widget.cards.take(6).toList();
  }

  Future<void> _onSelectMeaning(CustomFlashcard card) async {
    if (_selectedWord == null) return;
    if (_selectedWord == card.word) {
      setState(() {
        _matchedWords.add(card.word);
        _selectedWord = null;
      });
      if (_matchedWords.length == _roundCards.length) {
        await XpService.instance.addXp(20, reason: 'ocr_memory_match');
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Xuất sắc! 🎉'),
            content: const Text('Bạn đã ghép đúng tất cả cặp từ và nhận +20 XP!'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Xong'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.pop(context);
      }
    } else {
      setState(() => _selectedWord = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa khớp, thử lại nhé!'),
          duration: Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final meanings = List<CustomFlashcard>.from(_roundCards)..shuffle(Random(42));
    return Scaffold(
      appBar: AppBar(
        title: Text('Memory Match (${_matchedWords.length}/${_roundCards.length})'),
        backgroundColor: const Color(0xFF7C3AED),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: ListView(
                children: _roundCards.map((c) {
                  final matched = _matchedWords.contains(c.word);
                  final selected = _selectedWord == c.word;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ElevatedButton(
                      onPressed: matched
                          ? null
                          : () => setState(() => _selectedWord = c.word),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selected
                            ? const Color(0xFF7C3AED)
                            : Colors.white,
                        foregroundColor:
                            selected ? Colors.white : Colors.black87,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(c.word,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ListView(
                children: meanings.map((c) {
                  final matched = _matchedWords.contains(c.word);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      onPressed: matched ? null : () => _onSelectMeaning(c),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(c.meaning, textAlign: TextAlign.center),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OcrWordScrambleScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  const _OcrWordScrambleScreen({required this.cards});

  @override
  State<_OcrWordScrambleScreen> createState() => _OcrWordScrambleScreenState();
}

class _OcrWordScrambleScreenState extends State<_OcrWordScrambleScreen> {
  int _index = 0;
  final TextEditingController _answerCtrl = TextEditingController();
  late String _scrambled;

  @override
  void initState() {
    super.initState();
    _prepareWord();
  }

  void _prepareWord() {
    final chars = widget.cards[_index].word.split('')..shuffle();
    _scrambled = chars.join(' ');
    _answerCtrl.clear();
  }

  Future<void> _check() async {
    final target = widget.cards[_index].word.toLowerCase();
    final ans = _answerCtrl.text.trim().toLowerCase();
    if (ans == target) {
      if (_index + 1 < widget.cards.length) {
        setState(() {
          _index++;
          _prepareWord();
        });
      } else {
        await XpService.instance.addXp(20, reason: 'ocr_word_scramble');
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Hoàn thành! 🎉'),
            content: const Text('Bạn đã giải hết các từ xáo trộn và nhận +20 XP!'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Xong'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.pop(context);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa đúng rồi, thử lại nhé!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Word Scramble (${_index + 1}/${widget.cards.length})'),
        backgroundColor: const Color(0xFFD97706),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Gợi ý nghĩa: ${card.meaning}',
                style: const TextStyle(fontSize: 16, color: Colors.black54)),
            const SizedBox(height: 16),
            Text(
              _scrambled.toUpperCase(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _answerCtrl,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: 'Nhập từ đúng...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _check,
              child: const Text('Kiểm tra'),
            ),
          ],
        ),
      ),
    );
  }
}
