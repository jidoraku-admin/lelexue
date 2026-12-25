// 脚本化试玩（非真人，决定 0069）：从入口开始，第一单元 1★ → 第二单元开放；
// 单元内 2★ 在 1★ 达到前不可点。全面自评 2026-12-13。
import 'package:shared/widgets/widgets.dart';

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

Map<String, String> _answers(String set) {
  final root = jsonDecode(
    File('assets/rj/g9a/data/chemistry_unit1_questions.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final s = (root['sets'] as List).cast<Map<String, dynamic>>().firstWhere(
    (x) => x['set'] == set,
  );
  return {
    for (final q in (s['questions'] as List).cast<Map<String, dynamic>>())
      q['prompt'] as String:
          ((q['options'] as List)[q['answerIndex'] as int]) as String,
  };
}

Widget _app(ProgressStorage storage) => MaterialApp(
  home: buildSubjectEntry(
    userId: UserId('playtest'),
    subject: SubjectCode.chemistry,
    onExit: () {},
    storage: storage,
  ),
);

/// 全对学生做完一组选择题，回到入口。
Future<int> _playAllCorrect(WidgetTester tester, String set) async {
  final answers = _answers(set);
  var n = 0;
  for (var i = 0; i < 20; i++) {
    // 结算页「学到了什么」会列出题干，到结算页就收手。
    if (find.byKey(const Key('guide-cleared')).evaluate().isNotEmpty) break;
    final prompt = answers.keys.firstWhere(
      (p) => find.text(p).evaluate().isNotEmpty,
      orElse: () => '',
    );
    if (prompt.isEmpty) break;
    // 选项按题 id 洗牌（C-IN-64），按正确项文字点选。
    await tester.tap(
      find.descendant(
        of: find.byType(ChoiceTile),
        matching: find.text(answers[prompt]!),
      ),
    );
    await tester.pump();
    n++;
    final next = find.text('下一题');
    if (next.evaluate().isNotEmpty) {
      await tester.tap(next);
    } else {
      await tester.tap(find.text('查看结果'));
    }
    await tester.pump();
  }
  await tester.ensureVisible(find.text('回到课程'));
  await tester.pump();
  await tester.tap(find.text('回到课程'));
  await tester.pumpAndSettle();
  return n;
}

void main() {
  setUp(() => rootBundle.clear());

  testWidgets('新学生：只开放第一单元；1★ 全对后第二单元开放，2★ 依序开放，重进保留', (tester) async {
    final storage = InMemoryProgressStorage();
    // 先学后练（C-IN-12）：本用例测单元开放，先把全部课标为已学。
    final learn = LearnProgress(storage: storage, userId: UserId('playtest'));
    for (final lesson in chemistryLessons) {
      await learn.markLearned(lesson.id);
    }
    await tester.pumpWidget(_app(storage));
    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 1 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);

    // 2★ 题组在 1★ 之前不可点。
    await findInEntry(tester, find.text('应用 2★ · 物理变化与化学变化（先让本组知识点达到 1★）'));
    await findInEntry(tester, find.byKey(const Key('chem-unit-2-hint')));
    expect(find.text('实验 · 氧气的收集'), findsNothing);

    var answered = 0;
    for (final (label, set) in [
      ('认识 1★ · 物理变化与化学变化', 'U1A'),
      ('认识 1★ · 仪器与基本操作', 'U1B'),
    ]) {
      await findInEntry(tester, find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      answered += await _playAllCorrect(tester, set);
    }
    debugPrint('[playtest] 化学｜全对学生｜第一单元 1★ 两组共作答 $answered 题');

    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 2 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);
    await findInEntry(tester, find.text('应用 2★ · 物理变化与化学变化'));
    await findInEntry(tester, find.text('实验 · 氧气的收集'));
    expect(find.byKey(const Key('chem-unit-3-hint')), findsOneWidget);

    // 重进入口：进度保留。
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(storage));
    await findInEntry(tester, find.byKey(const Key('chem-progress')));
    expect(find.text('已开放 2 / 7 个单元；本单元知识点全部达到 1★ 后开放下一单元'), findsOneWidget);
  });

  testWidgets('第 3、4、6、7 单元的现象预测已接入入口', (tester) async {
    final storage = await unlockedStorage(UserId('playtest'));
    await tester.pumpWidget(_app(storage));
    // 预测页按课挂载、按序号命名（不再露出内部编号）。
    for (final lesson in ['u03.l1', 'u04.l2', 'u06.l2', 'u07.l1']) {
      await findInEntry(tester, find.byKey(Key('chem-lesson-$lesson')));
      await findInEntry(tester, find.byKey(Key('chem-lesson-$lesson-play-1')));
    }
  });

  test('hub 中按包路径读取化学资源', () async {
    final asked = <String>[];
    final bundle = ChemistryAssetBundle(_FakeBundle(asked));
    final raw = await bundle.loadString(
      'assets/rj/g9a/data/chemistry_units.json',
    );
    expect(raw, 'ok');
    expect(asked, [
      'assets/rj/g9a/data/chemistry_units.json',
      'packages/lelexue_chemistry/assets/rj/g9a/data/chemistry_units.json',
    ]);
  });
}

class _FakeBundle extends AssetBundle {
  _FakeBundle(this.asked);
  final List<String> asked;

  @override
  Future<ByteData> load(String key) async => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    asked.add(key);
    if (key.startsWith('packages/')) return 'ok';
    throw FlutterError('Unable to load asset: $key');
  }
}
