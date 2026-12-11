import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/utils/word_scramble_clues.dart';

void main() {
  test('scrambling terminates for empty, single and identical letters', () {
    expect(scrambleLetters(''), isEmpty);
    expect(scrambleLetters('A'), ['A']);
    expect(scrambleLetters('AAAA').join(), 'AAAA');
  });

  test('scrambling preserves repeated letters and changes playable words', () {
    for (final word in ['APPLE', 'WATERMELON', 'STRAWBERRY']) {
      final shuffled = scrambleLetters(word);
      expect(shuffled.join(), isNot(word));
      expect([...shuffled]..sort(), word.split('')..sort());
    }
  });
}
