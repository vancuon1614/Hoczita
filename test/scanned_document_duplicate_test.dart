import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/features/learn/services/scanned_document_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = ScannedDocumentService.instance;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    await XpService.instance.loadXp();
  });

  test(
    'duplicate titles do not create a second document or grant extra XP',
    () async {
      await service.saveDocument(
        title: 'Bài học',
        subject: 'Tiếng Anh',
        rawText: 'Apple',
      );
      final xp = XpService.instance.notifier.value.xp;
      await expectLater(
        service.saveDocument(
          title: '  BÀI   HỌC  ',
          subject: 'Khoa học',
          rawText: 'Nước',
        ),
        throwsA(isA<DuplicateDocumentTitleException>()),
      );
      expect((await service.getDocuments()).length, 1);
      expect(XpService.instance.notifier.value.xp, xp);
    },
  );

  test('two concurrent requests cannot save the same title', () async {
    final results = await Future.wait([
      service
          .saveDocument(title: 'Unit 1', subject: 'Tiếng Anh', rawText: 'Apple')
          .then((_) => true, onError: (_) => false),
      service
          .saveDocument(
            title: 'unit 1',
            subject: 'Tiếng Anh',
            rawText: 'Banana',
          )
          .then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((saved) => saved).length, 1);
    expect((await service.getDocuments()).length, 1);
  });

  test('different languages and accents remain distinct titles', () async {
    for (final title in ['Bài học', 'Bai hoc', 'Lesson']) {
      await service.saveDocument(
        title: title,
        subject: 'Tiếng Anh',
        rawText: 'Apple',
      );
    }
    expect((await service.getDocuments()).length, 3);
  });

  test('a rejected duplicate does not block later saves', () async {
    await service.saveDocument(
      title: 'Unit 1',
      subject: 'Tiếng Anh',
      rawText: 'Apple',
    );
    try {
      await service.saveDocument(
        title: 'Unit 1',
        subject: 'Tiếng Anh',
        rawText: 'Banana',
      );
    } catch (_) {}
    await service.saveDocument(
      title: 'Unit 2',
      subject: 'Tiếng Anh',
      rawText: 'Cat',
    );
    expect((await service.getDocuments()).length, 2);
  });

  test('different concurrent titles both remain in the cache', () async {
    final saved = await Future.wait([
      service.saveDocument(
        title: 'Unit 1',
        subject: 'Tiếng Anh',
        rawText: 'Apple',
      ),
      service.saveDocument(
        title: 'Unit 2',
        subject: 'Tiếng Anh',
        rawText: 'Cat',
      ),
    ]);
    expect((await service.getDocuments()).length, 2);
    expect(saved.map((doc) => doc.id).toSet().length, 2);
  });

  test('blank title is rejected without storing a document', () async {
    await expectLater(
      service.saveDocument(title: '  ', subject: 'Tiếng Anh', rawText: 'Apple'),
      throwsArgumentError,
    );
    expect(await service.getDocuments(), isEmpty);
  });

  test('a deleted title can be used again', () async {
    final doc = await service.saveDocument(
      title: 'Unit 1',
      subject: 'Tiếng Anh',
      rawText: 'Apple',
    );
    await service.deleteDocument(doc);
    await service.saveDocument(
      title: 'Unit 1',
      subject: 'Tiếng Anh',
      rawText: 'Banana',
    );
    expect((await service.getDocuments()).single.rawText, 'Banana');
  });
}
