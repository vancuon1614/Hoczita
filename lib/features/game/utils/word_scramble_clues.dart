import 'dart:convert';

import 'package:flutter/services.dart';

import '../constants/game_content.dart';

List<String> scrambleLetters(String word) {
  final letters = word.split('')..shuffle();
  if (letters.join() == word && letters.isNotEmpty) {
    final different = letters.indexWhere((letter) => letter != letters.first);
    if (different >= 0) {
      final first = letters.first;
      letters[0] = letters[different];
      letters[different] = first;
    }
  }
  return letters;
}

class WordScrambleClues {
  static const _definitions = {
    'APPLE': 'A sweet, crunchy fruit, usually red or green.',
    'BANANA': 'A long, yellow fruit with a curved shape.',
    'ORANGE': 'A round citrus fruit with a thick peel.',
    'SCHOOL': 'A place where students go to learn.',
    'TEACHER': 'A person who helps students learn new things.',
    'FRIEND': 'A person you know well and like to play with.',
    'FAMILY': 'A group of people who are related to each other.',
    'FLOWER': 'The colorful blossom of a plant.',
    'GARDEN': 'An area where plants and flowers grow.',
    'SUMMER': 'The warmest season of the year.',
    'RAINBOW': 'A colorful arc that appears in the sky after rain.',
  };

  static const _categories = {
    'animal': 'Animals',
    'fruits': 'Fruit',
    'vegatable': 'Vegetables',
    'vegetable': 'Vegetables',
    'vegetables': 'Vegetables',
    'transportation': 'Transportation',
    'school': 'School',
    'home': 'Home',
    'nature': 'Nature',
    'space': 'Space',
    'sea': 'Sea Life',
    'toy': 'Toys',
    'clothing': 'Clothing',
    'food': 'Food',
  };

  static const _examples = {
    'RAINBOW': 'After the rain, we saw a bright rainbow.',
    'CHERRY': 'A shiny red cherry sat on top of the cupcake.',
    'BOOK': 'I borrowed a book from the library.',
    'RAIN': 'The rain made puddles on the sidewalk.',
    'ROBOT': 'The robot walked across the floor and waved.',
    'GLASSES': 'He wears glasses to see the words clearly.',
    'BURGER': 'I ordered a burger with lettuce and pickles.',
  };

  final Map<String, String> _bundledExamples;

  const WordScrambleClues([this._bundledExamples = const {}]);

  static Future<WordScrambleClues> load(AssetBundle bundle) async {
    final json = await bundle.loadString('assets/data/vocab_config.json');
    final words = (jsonDecode(json) as Map<String, dynamic>)['words'] as List;
    return WordScrambleClues({
      for (final word in words.cast<Map<String, dynamic>>())
        if (word['en'] is String && word['example'] is String)
          (word['en'] as String).trim().toUpperCase(): word['example'] as String,
    });
  }

  String category(VocabItem item) =>
      _categories[item.category.trim().toLowerCase()] ?? 'Vocabulary';

  String hint(String word) =>
      _definitions[word] ?? 'Find the word that matches the clue below.';

  String example(String word) {
    final sentence = _examples[word] ?? _bundledExamples[word];
    final answer = RegExp('\\b$word(?=(?:es|s)?\\b)', caseSensitive: false);
    if (sentence != null && answer.hasMatch(sentence)) {
      return sentence.replaceAll(answer, '_____');
    }
    return 'A word that starts with ${word[0]} is _____.';
  }
}
