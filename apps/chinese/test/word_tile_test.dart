// CH-86 要求页 02：词卡拖拼的 session、适配层、页面测试。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_tile_adapter.dart';
import 'package:lelexue_chinese/domain/word_tile_data.dart';
import 'package:lelexue_chinese/domain/word_tile_session.dart';
import 'package:lelexue_chinese/ui/word_tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

import 'volume_paths.dart';

List<WordTileItem> _unit(int n) {
  final f = File('$testVolumeDir/chinese-unit$n.json');
  final data = ChineseUnitData.fromJson(
    jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
  );
  return wordTileFromUnitRecords(data.sentenceFills);
}

List<WordTileItem> _synthetic() => [
  WordTileItem(
    id: 'a',
    sentence: '他___地跑',
    candidates: ['飞快', '慢慢', '高兴'],
    answers: ['飞快'],
    hints: {'慢慢': '跑得很慢'},
  ),
  WordTileItem(
    id: 'b',
    sentence: '___的花开在___里',
    candidates: ['红红', '花园', '大声', '快乐'],
    answers: ['红红', '花园'],
  ),
];

void main() {
  group('WordTileSession', () {
    test('放入、换词、取出，句子随之变化', () {
      final s = WordTileSession(_synthetic(), (_) {});
      expect(s.currentSentence, '他___地跑');
      s.place(0, '慢慢');
      expect(s.currentSentence, '他慢慢地跑');
      s.place(0, '飞快'); // 换词不限次
      expect(s.currentSentence, '他飞快地跑');
      expect(s.tray, ['慢慢', '高兴']);
      s.remove(0);
      expect(s.currentSentence, '他___地跑');
      expect(s.hintFor('慢慢'), '跑得很慢');
      expect(s.hintFor('高兴'), isNull);
    });

    test('确认：对则进下一句并上报；没填完不能确认', () {
      final got = <GameAnswer>[];
      final s = WordTileSession(_synthetic(), got.add);
      expect(s.confirm, throwsStateError);
      s.place(0, '飞快');
      expect(s.confirm(), WordTileOutcome.correct);
      expect(got.single.itemId, 'a');
      expect(got.single.correct, isTrue);
      expect(s.step, 1);
    });

    test('双空句：词在两个空之间移动；全对才算对', () {
      final s = WordTileSession(_synthetic(), (_) {});
      s.place(0, '飞快');
      s.confirm();
      s.place(0, '花园');
      s.place(1, '花园'); // 从空 0 移到空 1
      expect(s.slots, [null, '花园']);
      s.place(0, '红红');
      expect(s.confirm(), WordTileOutcome.correct);
      expect(s.isDone, isTrue);
      expect(s.usedRight, 3);
    });

    test('错答再试：清空重来，上报 correct=false；连错 2 次只留两个候选；不计入用对的词', () {
      final got = <GameAnswer>[];
      final s = WordTileSession(_synthetic(), got.add);
      s.place(0, '慢慢');
      expect(s.confirm(), WordTileOutcome.wrong);
      expect(s.slots, [null]);
      expect(s.visibleCandidates.length, 3);
      s.place(0, '高兴');
      s.confirm();
      expect(s.wrongCount, 2);
      expect(s.visibleCandidates.length, 2);
      expect(s.visibleCandidates, contains('飞快'));
      s.place(0, '飞快');
      expect(s.confirm(), WordTileOutcome.correct);
      expect(got.map((a) => a.correct), [false, false, true]);
      expect(s.usedRight, 0);
      expect(s.wrongCount, 0);
    });

    test('非法输入', () {
      expect(() => WordTileSession([], (_) {}), throwsArgumentError);
      final s = WordTileSession(_synthetic(), (_) {});
      expect(() => s.place(0, '不存在'), throwsArgumentError);
      expect(() => s.place(3, '飞快'), throwsRangeError);
    });
  });

  group('数据与适配层（换一份数据仍通过）', () {
    for (final n in [1, 2]) {
      test('第 $n 单元：旧句中选词转词卡，答案与旧数据一致，且能被 session 答完', () {
        final f = File('$testVolumeDir/chinese-unit$n.json');
        final data = ChineseUnitData.fromJson(
          jsonDecode(f.readAsStringSync()) as Map<String, dynamic>,
        );
        final items = _unit(n);
        expect(items, isNotEmpty);
        var reordered = 0;
        for (final old in data.sentenceFills) {
          final it = items.where((i) => i.id == old.id);
          if (it.isEmpty) continue; // 候选词重复的旧题不转
          expect(it.single.answers.single, old.options[old.answerIndex]);
          expect(it.single.sentence, old.sentence);
          expect(it.single.candidates, unorderedEquals(old.options));
          if (it.single.candidates.join() != old.options.join()) reordered++;
        }
        // CH-124：候选词盘按题 id 固定洗牌，顺序与旧数据不同的题应存在。
        expect(reordered, greaterThan(0));
        final got = <GameAnswer>[];
        final s = WordTileSession(items, got.add);
        while (!s.isDone) {
          final c = s.current!;
          for (var i = 0; i < c.blanks; i++) {
            s.place(i, c.answers[i]);
          }
          expect(s.confirm(), WordTileOutcome.correct);
        }
        expect(got.length, items.length);
        expect(got.every((a) => a.correct), isTrue);
      });
    }

    test('parseWordTileItems：可选 hints；坏数据抛 FormatException', () {
      final items = parseWordTileItems({
        'items': [
          {
            'id': 'x',
            'params': {
              'sentence': '___的雨',
              'candidates': ['细细', '大声'],
              'answers': ['细细'],
              'hints': {'大声': '雨不会大声'},
            },
          },
        ],
      });
      expect(items.single.hints['大声'], '雨不会大声');
      expect(
        () => parseWordTileItems({
          'items': [
            {
              'id': 'y',
              'params': {
                'sentence': '没有空',
                'candidates': ['a', 'b'],
                'answers': ['a'],
              },
            },
          ],
        }),
        throwsFormatException,
      );
    });
  });

  group('WordTilePage', () {
    testWidgets('点词卡后句子文本更新；确认判对；无计时控件', (tester) async {
      final got = <GameAnswer>[];
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(items: _synthetic(), onAnswer: got.add),
        ),
      );
      expect(find.textContaining('秒'), findsNothing);
      expect(find.text('他___地跑'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wt-word-慢慢')));
      await tester.pump();
      expect(find.text('他慢慢地跑'), findsOneWidget);
      expect(find.byKey(const ValueKey('wt-hint')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wt-slot-0'))); // 取出
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-word-飞快')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(got.single.correct, isTrue);
    });

    testWidgets('拖放：把词卡拖进空里句子更新；错答出讲解卡', (tester) async {
      final got = <GameAnswer>[];
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(items: _synthetic(), onAnswer: got.add),
        ),
      );
      await tester.drag(
        find.byKey(const ValueKey('wt-word-高兴')),
        tester.getCenter(find.byKey(const ValueKey('wt-slot-0'))) -
            tester.getCenter(find.byKey(const ValueKey('wt-word-高兴'))),
      );
      await tester.pump();
      expect(find.text('他高兴地跑'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(got.single.correct, isFalse);
      expect(find.byKey(const ValueKey('wt-wrong')), findsOneWidget);
      // 批次4：答错点出所选的词。
      expect(find.textContaining('「高兴」放在这里读不通'), findsOneWidget);
    });

    testWidgets('全部完成后说「你用对了 N 个词」', (tester) async {
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(
            items: _synthetic().take(1).toList(),
            onAnswer: (_) {},
            onComplete: () => done = true,
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('wt-word-飞快')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(find.text('你用对了 1 个词'), findsOneWidget);
      expect(done, isTrue);
    });

    testWidgets('CH-139：词卡拖拼共通结算页 golden，按钮可点', (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(
            items: _synthetic().take(1).toList(),
            onAnswer: (_) {},
            onComplete: () {},
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('wt-word-飞快')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(find.byType(SettlementPanel), findsOneWidget);
      expect(find.text('这一局学到了什么'), findsOneWidget);
      await expectLater(
        find.byType(SettlementPanel),
        matchesGoldenFile('goldens/ch139_word_tile_settlement.png'),
      );
    });

    testWidgets('CH-136 ①：分组，每组一结算，下一组继续，末组才算完成', (tester) async {
      var done = false;
      final got = <GameAnswer>[];
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(
            items:
                _synthetic().take(1).toList() +
                [
                  WordTileItem(
                    id: 'c',
                    sentence: '风___地吹',
                    candidates: ['轻轻', '大声'],
                    answers: ['轻轻'],
                  ),
                ],
            onAnswer: got.add,
            groupSize: 1,
            onComplete: () => done = true,
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('wt-word-飞快')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(find.text('第 1 / 2 组完成'), findsOneWidget);
      expect(done, isFalse);
      await tester.ensureVisible(find.text('下一组')); // 结算页加了「学到了什么」后需滚动
      await tester.pump();
      await tester.tap(find.text('下一组'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-word-轻轻')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(find.text('第 2 / 2 组完成'), findsOneWidget);
      expect(find.text('再玩一组'), findsOneWidget);
      expect(done, isTrue);
    });
  });
}
