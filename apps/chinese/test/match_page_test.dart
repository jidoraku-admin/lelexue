import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/game_kit/game_kit.dart';

ChineseUnitData loadData() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  group('配对界面', () {
    late List<GameAnswer> answers;
    late ChineseUnitData data;

    Future<void> pump(WidgetTester tester) async {
      answers = [];
      data = loadData();
      final n = data.matchPairs.length;
      await tester.pumpWidget(
        MaterialApp(
          home: MatchPage(
            config: buildMatchConfig(data, answers.add),
            rightOrder: List<int>.generate(n, (i) => n - 1 - i),
          ),
        ),
      );
    }

    testWidgets('显示全部字与拼音', (tester) async {
      await pump(tester);
      for (final p in data.matchPairs) {
        expect(find.text(p.char), findsOneWidget);
        expect(find.text(p.pinyin), findsOneWidget);
      }
      expect(find.text('已配对 0 / ${data.matchPairs.length}'), findsOneWidget);
    });

    testWidgets('点对一组：进度加一，上报正确', (tester) async {
      await pump(tester);
      final p = data.matchPairs.first;
      await tester.ensureVisible(find.byKey(ValueKey('left-${p.id}')));
      await tester.tap(find.byKey(ValueKey('left-${p.id}')));
      await tester.ensureVisible(find.byKey(ValueKey('right-${p.id}')));
      await tester.tap(find.byKey(ValueKey('right-${p.id}')));
      await tester.pump();
      expect(find.text('已配对 1 / ${data.matchPairs.length}'), findsOneWidget);
      expect(find.text('对了！'), findsOneWidget);
      expect(answers.single.correct, isTrue);
    });

    testWidgets('点错：提示再想想，上报错误', (tester) async {
      await pump(tester);
      final a = data.matchPairs[0];
      final b = data.matchPairs[1];
      await tester.ensureVisible(find.byKey(ValueKey('left-${a.id}')));
      await tester.tap(find.byKey(ValueKey('left-${a.id}')));
      await tester.ensureVisible(find.byKey(ValueKey('right-${b.id}')));
      await tester.tap(find.byKey(ValueKey('right-${b.id}')));
      await tester.pump();
      expect(find.text('再想想，读一读这个字'), findsOneWidget);
      expect(find.text('已配对 0 / ${data.matchPairs.length}'), findsOneWidget);
      expect(answers.single.correct, isFalse);
      // CH-66-b A2：答错翻讲解卡，点继续收起。
      expect(find.byKey(const ValueKey('explain-card')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('feedback-continue')));
      await tester.pump();
      expect(find.byKey(const ValueKey('explain-card')), findsNothing);
    });

    testWidgets('全部配对后可以重玩', (tester) async {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester);
      for (final p in data.matchPairs) {
        await tester.ensureVisible(find.byKey(ValueKey('left-${p.id}')));
        await tester.tap(find.byKey(ValueKey('left-${p.id}')));
        await tester.ensureVisible(find.byKey(ValueKey('right-${p.id}')));
        await tester.tap(find.byKey(ValueKey('right-${p.id}')));
        await tester.pump();
      }
      expect(find.text('全部配对完成！'), findsOneWidget);
      final n = data.matchPairs.length;
      expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
      expect(find.text('一次答对 $n / $n 题'), findsOneWidget);
      // CH-140：全部一次配对也列出「学到了什么」，并有「下一步」。
      expect(find.text('这一局学到了什么'), findsOneWidget);
      expect(find.text('下一步'), findsOneWidget);
      await tester.ensureVisible(find.text('再玩一组'));
      await tester.tap(find.text('再玩一组'));
      await tester.pump();
      expect(find.text('已配对 0 / ${data.matchPairs.length}'), findsOneWidget);
      expect(find.byKey(const ValueKey('session-result')), findsNothing);
    });

    testWidgets('连线全部配对后结算页附 golden（CH-137）', (tester) async {
      tester.view.physicalSize = const Size(480, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester);
      for (final p in data.matchPairs) {
        await tester.ensureVisible(find.byKey(ValueKey('left-${p.id}')));
        await tester.tap(find.byKey(ValueKey('left-${p.id}')));
        await tester.ensureVisible(find.byKey(ValueKey('right-${p.id}')));
        await tester.tap(find.byKey(ValueKey('right-${p.id}')));
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
      await expectLater(
        find.byKey(const ValueKey('session-result')),
        matchesGoldenFile('goldens/ch137_match_settlement.png'),
      );
    });
  });

  group('hub 入口', () {
    Future<List<int>> pumpEntry(
      WidgetTester tester, {
      Future<ChineseUnitData> Function()? loader,
    }) async {
      final exits = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => buildSubjectEntry(
              tocLoader: testTocLoader,
              userId: UserId('u-test'),
              subject: SubjectCode.chinese,
              onExit: () => exits.add(1),
              loader: loader ?? () async => loadData(),
              unitLearnLoader: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return exits;
    }

    testWidgets('进入配对并返回', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 3000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final exits = await pumpEntry(tester);
      expect(find.textContaining('乐乐学·语文'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('lesson-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('step-match')));
      await tester.pumpAndSettle();
      expect(find.byType(PairEliminatePage), findsOneWidget);
      await tester.tap(find.byKey(const Key('lesson-close')));
      await tester.pumpAndSettle();
      expect(find.byType(PairEliminatePage), findsNothing);
      expect(exits, isEmpty);
      await tester.tap(find.byKey(const Key('lesson-close')));
      expect(exits, hasLength(1));
    });

    testWidgets('加载失败时提示', (tester) async {
      await pumpEntry(
        tester,
        loader: () async => throw const FormatException('x'),
      );
      expect(find.text('题目加载失败，请稍后再试'), findsOneWidget);
    });
  });
}
