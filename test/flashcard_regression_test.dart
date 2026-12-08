import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/tts_service.dart';
import 'package:hoczita_app/features/game/constants/game_content.dart';
import 'package:hoczita_app/features/learn/services/advanced_vocab_api_service.dart';
import 'package:hoczita_app/features/learn/views/random_flashcard_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global/events',
    ]) {
      final channel = MethodChannel(name);
      messenger.setMockMethodCallHandler(channel, (_) async => 1);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    final sound = TtsService.instance.isEnabledNotifier;
    final previous = sound.value;
    sound.value = false;
    addTearDown(() => sound.value = previous);
  });

  testWidgets(
    'basic flashcards mount without reading inherited widgets in initState',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RandomFlashcardScreen()));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'basic flashcards exhaust a topic before repeating and avoid boundary repeats',
    () {
      const pool = [
        VocabItem('Dog', 'Chó', 'animal'),
        VocabItem('Cat', 'Mèo', 'animal'),
        VocabItem('Bird', 'Chim', 'animal'),
      ];
      final queue = <VocabItem>[];
      final drawn = <VocabItem>[];
      final random = Random(42);
      for (var cycle = 0; cycle < 3; cycle++) {
        RandomFlashcardScreen.drawNextCards(
          pool: pool,
          deckQueue: queue,
          destination: drawn,
          count: 3,
          random: random,
        );
        expect(drawn.skip(cycle * 3).map((item) => item.en).toSet(), {
          'Dog',
          'Cat',
          'Bird',
        });
        if (cycle > 0) {
          expect(drawn[cycle * 3].en, isNot(drawn[cycle * 3 - 1].en));
        }
      }
    },
  );

  test(
    'advanced flashcards load distinct filter levels from the bundled vocabulary',
    () async {
      final items = await AdvancedVocabApiService.instance.fetchAdvancedVocab(
        forceRefresh: true,
      );
      expect(items, isNotEmpty);
      expect(
        items.map((item) => item.level).toSet(),
        containsAll(['A1', 'A2', 'B1', 'B2']),
      );
    },
  );
}
