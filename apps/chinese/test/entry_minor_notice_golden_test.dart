import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'toc_fixture.dart';

// CH-162：390×844 手机首屏 golden（首次出现 / 点「知道了」后）。
Future<void> pumpPhone(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        // 只拍提示卡：目录去掉 storyFilm，首屏不出「看故事」卡片，golden 不随接片变化。
        tocLoader: testTocLoaderWithoutStoryFilms,
        userId: UserId('s-minor'),
        subject: SubjectCode.chinese,
        onExit: () {},
        loader: () => loadUnitData(1),
        minorStateTransport: (_) async => {
          'minor': true,
          'restrictions': ['no_social', 'no_purchase'],
        },
        storage: InMemoryProgressStorage(),
      ),
    ),
  );
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i >= 20 &&
        find.byKey(const ValueKey('minor-notice')).evaluate().isNotEmpty) {
      break;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CH-162 golden：390×844 首次出现提示卡', (tester) async {
    await pumpPhone(tester);
    expect(find.byKey(const ValueKey('minor-notice')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ch162_minor_notice_first.png'),
    );
  });
}
