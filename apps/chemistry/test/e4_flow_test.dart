import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';
import 'unit1_fixture.dart';

Widget _app() => MaterialApp(
  home: Builder(
    builder: (_) => buildSubjectEntry(
      userId: UserId('test-user'),
      storage: _storage['test-user'],
      subject: SubjectCode.chemistry,
      onExit: () {},
    ),
  ),
);

final Map<String, ProgressStorage> _storage = {};

final e4Questions = loadE4Fixture();

void main() {
  setUp(() async {
    _storage['test-user'] = await unlockedStorage(UserId('test-user'));
  });

  testWidgets('入口中 E4 位于 E3 之后', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    await findInEntry(tester, find.text('实验 · 氧气的检验'));
    await findInEntry(tester, find.text('实验 · 木炭、铁丝在氧气中燃烧'));
    final y3 = tester.getTopLeft(find.text('实验 · 氧气的检验')).dy;
    final y4 = tester.getTopLeft(find.text('实验 · 木炭、铁丝在氧气中燃烧')).dy;
    expect(y3 < y4, isTrue);
  });

  testWidgets('E4 从入口进入并完成全部作答，每一步都显示安全提示', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    await findInEntry(tester, find.text('实验 · 木炭、铁丝在氧气中燃烧'));
    await tester.tap(find.text('实验 · 木炭、铁丝在氧气中燃烧'));
    await tester.pumpAndSettle();

    for (final q in e4Questions) {
      expect(find.text(q.prompt), findsOneWidget);
      expect(find.text('安全提示：${e4SafetyNotice()}'), findsOneWidget);
      await tester.tap(find.text(q.options[q.answerIndex]));
      await tester.pump();
      expect(find.text('答对了。'), findsOneWidget);
      expect(find.text('安全提示：${e4SafetyNotice()}'), findsOneWidget);
      await tester.tap(find.text(q == e4Questions.last ? '查看结果' : '下一题'));
      await tester.pump();
    }

    expect(
      find.textContaining('本轮答对 ${e4Questions.length} / ${e4Questions.length}'),
      findsOneWidget,
    );
  });

  testWidgets('E4 石灰水题选错：判为错误并显示正确答案', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    await findInEntry(tester, find.text('实验 · 木炭、铁丝在氧气中燃烧'));
    await tester.tap(find.text('实验 · 木炭、铁丝在氧气中燃烧'));
    await tester.pumpAndSettle();

    for (final q in e4Questions.take(4)) {
      await tester.tap(find.text(q.options[q.answerIndex]));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    final q5 = e4Questions[4];
    expect(q5.prompt, contains('澄清石灰水'));
    await tester.tap(find.text('石灰水没有变化'));
    await tester.pump();
    expect(find.textContaining('正确答案是：石灰水变浑浊'), findsOneWidget);
    expect(find.text(q5.explanation), findsOneWidget);
  });
}
