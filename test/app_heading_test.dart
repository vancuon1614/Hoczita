import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/widgets/app_heading.dart';

void main() {
  testWidgets(
    'only selected headings are emphasized and controls keep their text',
    (tester) async {
      const gameName = 'Word Scramble';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const AppHeading(
                  'Hồ sơ của bạn',
                  style: TextStyle(fontWeight: FontWeight.w400),
                ),
                const AppHeading(
                  gameName,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text('Câu tiếp theo'),
                ),
                const Text('Dog — con chó'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('HỒ SƠ CỦA BẠN'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('HỒ SƠ CỦA BẠN')).style!.fontWeight,
        FontWeight.w700,
      );
      expect(
        tester.widget<Text>(find.text('Word Scramble')).style!.fontWeight,
        FontWeight.w800,
      );
      expect(find.widgetWithText(TextButton, 'Câu tiếp theo'), findsOneWidget);
      expect(find.text('Dog — con chó'), findsOneWidget);
      expect(gameName, 'Word Scramble');
      expect(
        tester.widget<Text>(find.text('HỒ SƠ CỦA BẠN')).style!.color,
        const Color(0xFF0047AB),
      );
    },
  );
  testWidgets('selected headings use blue except white activity statistics', (
    tester,
  ) async {
    const titles = [
      'Thống kê hoạt động',
      'Hệ thống Mini-Game',
      'Thông tin tài khoản',
      'Đổi mật khẩu',
      'Cập nhật thông tin',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            for (final title in titles) AppHeading(title),
            const AppHeading(
              'Kế hoạch & Tiến độ học tập',
              style: TextStyle(fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
    for (final title in titles) {
      final text = tester.widget<Text>(find.text(title.toUpperCase()));
      expect(text.style!.fontWeight!.value, greaterThanOrEqualTo(700));
      expect(
        text.style!.color,
        title == 'Thống kê hoạt động' ? Colors.white : const Color(0xFF0047AB),
      );
    }
    expect(
      tester
          .widget<Text>(find.text('Kế hoạch & Tiến độ học tập'))
          .style!
          .fontWeight,
      FontWeight.w400,
    );
  });
}
