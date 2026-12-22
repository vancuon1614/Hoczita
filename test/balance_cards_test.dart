import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';

void main() {
  test('balance cards obey value, count, order, relation, run and diff rules', () {
    for (var run = 0; run < 200; run++) {
      final questions = GameContent.getComparisonQuestions();
      expect(questions.length, 10);

      var eqCount = 0;
      var gtCount = 0;
      var ltCount = 0;
      var lastDir = '';
      var dirRun = 0;

      for (final q in questions) {
        for (final cards in [q.leftValues, q.rightValues]) {
          expect(cards.length, inInclusiveRange(1, 4));
          expect(cards.every((v) => v > 0 && v < 300), isTrue);
          if (cards.length >= 3) {
            expect(cards.where((v) => v > 100 && v < 200).length,
                cards.length == 4 ? 2 : 1);
            expect(cards.every((v) => v < 100 || (v > 100 && v < 200)), isTrue);
          }
          if (cards.length == 4) {
            expect([for (var i = 0; i < 4; i++) for (var j = i + 1; j < 4; j++) (cards[i] + cards[j]) % 10].contains(0), isTrue);
          }
          final sorted = [...cards]..sort();
          expect(cards.toString() == sorted.toString() ||
              cards.toString() == sorted.reversed.toList().toString(), isTrue);
        }

        final left = q.leftValues.fold(0, (a, b) => a + b);
        final right = q.rightValues.fold(0, (a, b) => a + b);
        final diff = (left - right).abs();

        if (left == right) {
          eqCount++;
          lastDir = '';
          dirRun = 0;
        } else {
          expect(diff, inInclusiveRange(1, 100));
          final dir = left > right ? '>' : '<';
          if (dir == '>') {
            gtCount++;
          } else {
            ltCount++;
          }
          if (dir == lastDir) {
            dirRun++;
          } else {
            lastDir = dir;
            dirRun = 1;
          }
          expect(dirRun, lessThanOrEqualTo(3));
        }

        final expected = left == right ? 'Bằng nhau' :
            ((left > right) == q.prompt.contains('lớn') ? 'Bên trái' : 'Bên phải');
        expect(q.correctAnswer, expected);
      }

      expect(eqCount, inInclusiveRange(1, 2));
      expect((gtCount - ltCount).abs(), lessThanOrEqualTo(1));
    }
  });
}
