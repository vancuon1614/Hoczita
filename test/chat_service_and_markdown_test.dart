import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/chat/services/chat_service.dart';
import 'package:hoczita_app/features/chat/views/chat_panel.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';

void main() {
  group('parseChatMarkdown', () {
    const baseStyle = TextStyle(fontSize: 15, color: Colors.black);

    test('parses **bold** and *italic* without leaving raw asterisks', () {
      final spans = parseChatMarkdown(
        '1. **Dog** (/dɒɡ/) - *Con chó*',
        baseStyle,
      );

      final textSpans = spans.whereType<TextSpan>().toList();
      final rendered = textSpans.map((s) => s.text).join();
      expect(rendered, '1. Dog (/dɒɡ/) - Con chó');

      final boldSpan = textSpans.firstWhere((s) => s.text == 'Dog');
      expect(boldSpan.style?.fontWeight, FontWeight.w700);

      final italicSpan = textSpans.firstWhere((s) => s.text == 'Con chó');
      expect(italicSpan.style?.fontStyle, FontStyle.italic);
    });

    test(
      'preserves multiplication operators with spaces like 5 * 3 and 2 * 3 + 4 * 5',
      () {
        final singleOp = parseChatMarkdown(
          '5 * 3 = 15',
          baseStyle,
        ).whereType<TextSpan>().map((s) => s.text).join();
        expect(singleOp, '5 * 3 = 15');

        final multiOps = parseChatMarkdown(
          '2 * 3 + 4 * 5 = 26',
          baseStyle,
        ).whereType<TextSpan>().toList();
        expect(multiOps.map((s) => s.text).join(), '2 * 3 + 4 * 5 = 26');
        expect(
          multiOps.any((s) => s.style?.fontStyle == FontStyle.italic),
          isFalse,
        );
      },
    );
  });

  group('ChatService Offline & Sync Integration', () {
    tearDown(() {
      ChatService.instance.vocabOverride = null;
    });

    test(
      'handles land animals with Telex typo without falling back to Friend or Sea animals',
      () async {
        final result = await ChatService.instance.generateOfflineReplyForTest(
          'các loài động vật ở trên cạn bằng biếng anh',
        );
        expect(result.text, contains('Land Animals'));
        expect(result.text, contains('Lion'));
        expect(result.text, isNot(contains('Friend')));
        expect(result.text, isNot(contains('Sea Animals')));
      },
    );

    test('serves dynamic sea animals from synced vocab items', () async {
      final result = await ChatService.instance.generateOfflineReplyForTest(
        'hãy cho tôi ví dụ về các loài động vật ở dưới biển bằng tiếng anh',
      );
      expect(result.text, contains('Sea Animals'));
      expect(result.text, contains('Dolphin'));
      expect(result.text, contains('Shark'));
    });

    test(
      'supports additional vocab_config topics such as space, vegetables and toys',
      () async {
        final spaceReply = await ChatService.instance
            .generateOfflineReplyForTest('cho mình từ vựng chủ đề vũ trụ');
        expect(spaceReply.text, contains('Astronaut'));
        expect(spaceReply.text, contains('Spaceship'));

        final vegReply = await ChatService.instance.generateOfflineReplyForTest(
          'kể tên các loại rau củ bằng tiếng anh',
        );
        expect(vegReply.text, contains('Carrot'));
        expect(vegReply.text, contains('Tomato'));

        final toyReply = await ChatService.instance.generateOfflineReplyForTest(
          'từ vựng về đồ chơi',
        );
        expect(toyReply.text, contains('Soccer'));
        expect(toyReply.text, contains('Robot'));
      },
    );

    test(
      'reflects Cloud-updated vocab items immediately and attaches VocabItem card',
      () async {
        ChatService.instance.vocabOverride = [
          const VocabItem(
            'Penguin',
            'Chim cánh cụt',
            'sea',
            transcription: '/ˈpeŋ.ɡwɪn/',
            example: 'Penguins waddle happily on the ice.',
          ),
          ...GameContent.defaultVocab,
        ];

        final lookupReply = await ChatService.instance
            .generateOfflineReplyForTest('chim cánh cụt tiếng anh là gì?');
        expect(lookupReply.text, contains('Penguin'));
        expect(lookupReply.text, contains('/ˈpeŋ.ɡwɪn/'));
        expect(lookupReply.attachedVocab?.en, 'Penguin');

        final seaReply = await ChatService.instance.generateOfflineReplyForTest(
          'từ vựng tiếng Anh về động vật dưới biển gồm những con nào',
        );
        expect(seaReply.text, contains('Penguin'));
      },
    );

    test(
      'keeps exact single-word dictionary lookup for gia đình and attaches Dog card',
      () async {
        final familyReply = await ChatService.instance
            .generateOfflineReplyForTest('gia đình tiếng anh là gì');
        expect(familyReply.text, contains('Family'));

        final dogReply = await ChatService.instance.generateOfflineReplyForTest(
          'con chó tiếng anh là gì',
        );
        expect(dogReply.text, contains('Dog'));
        expect(dogReply.attachedVocab?.en, 'Dog');
      },
    );

    test('computes arithmetic queries offline', () async {
      final mathReply = await ChatService.instance.generateOfflineReplyForTest(
        '5 + 3',
      );
      expect(mathReply.text, contains('5 + 3 = 8'));
    });

    test(
      'scope output checks preserve safe bold arithmetic and vocabulary',
      () {
        for (final text in [
          '**5 + 3 = 8**',
          'Bạn có **2 quả táo**.',
          '**Dog** (/dɒɡ/)',
        ]) {
          final reply = ChatService.instance.parseRemoteReply(200, {
            'reply': text,
          }, '5 + 3');
          expect(reply?.text, text);
        }
      },
    );

    test('remote answers cannot introduce prohibited subjects', () {
      final result = ChatService.instance.parseRemoteReply(200, {
        'reply': 'Đạo hàm của x^2 là 2x.',
      }, 'con chó tiếng anh là gì');
      expect(
        result?.text,
        'Xin lỗi, câu hỏi này vượt ngoài phạm vi cho phép của mình. HocDi chỉ hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản thôi bạn nhé!',
      );
      expect(result?.attachedVocab, isNull);
    });

    test(
      'a remote scope refusal does not attach an unrelated vocabulary answer',
      () {
        final result = ChatService.instance.parseRemoteReply(200, {
          'reply':
              'Xin lỗi, câu hỏi này vượt ngoài phạm vi cho phép của mình. HocDi chỉ hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản thôi bạn nhé!',
        }, 'con chó tiếng anh là gì');
        expect(result, isNotNull);
        expect(result!.attachedVocab, isNull);
      },
    );

    test('parseRemoteReply rejects fake fallback phrases and HTTP errors', () {
      expect(
        ChatService.instance.parseRemoteReply(200, {
          'reply': 'Xin lỗi, mình chưa hiểu câu hỏi. Bạn thử hỏi lại nhé! 😊',
        }, 'con chó là gì'),
        isNull,
      );

      expect(
        ChatService.instance.parseRemoteReply(502, {
          'error': 'upstream_unavailable',
        }, 'con chó là gì'),
        isNull,
      );

      final valid = ChatService.instance.parseRemoteReply(200, {
        'reply': '**Con chó** trong tiếng Anh là **Dog**!',
      }, 'con chó là gì');
      expect(valid, isNotNull);
      expect(valid!.text, contains('Dog'));
      expect(valid.attachedVocab?.en, 'Dog');
    });
  });
}
