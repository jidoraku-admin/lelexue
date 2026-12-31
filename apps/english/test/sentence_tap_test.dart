import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/en_one_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/settlement_panel.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';
import 'package:lelexue_english/ui/sentence_tap_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-398：点词成句——判定逻辑、数据校验、冒烟（390、1280 宽能玩到结算页）。
const _unit = 'assets/data/pep/unit1.json';

const _items = [
  SentenceTapItem(id: 'a', en: 'I like red apples.', zh: '我喜欢红苹果。'),
  SentenceTapItem(id: 'b', en: 'Nice to meet you.', zh: '很高兴认识你。'),
];

const _pendingAudio = {"Hello! I'm Mike Black.", 'Hi! My name is Wu Binbin.'};

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  group('SentenceTapRound', () {
    test('按顺序点对拼成整句，点错不扣分只计数', () {
      final r = SentenceTapRound(items: _items, seed: 1);
      expect(r.cards.join(' ') == 'I like red apples.', isFalse, reason: '要打乱');
      final wrong = r.cards.indexWhere((c) => c != 'I');
      expect(r.tap(wrong), isFalse);
      expect(r.wrongInItem, 1);
      expect(r.placed, 0);
      for (final w in ['I', 'like', 'red', 'apples.']) {
        expect(r.tap(r.cards.indexOf(w)), isTrue);
      }
      expect(r.itemDone, isTrue);
      expect(r.built.join(' '), 'I like red apples.');
      expect(r.learned, hasLength(1));
      expect(r.isFinished, isFalse);
      r.next();
      expect(r.index, 1);
      expect(r.placed, 0);
    });

    test('点错 2 次自动亮出下一张；提示指向下一张且不计错', () {
      final r = SentenceTapRound(items: _items, seed: 2);
      final bad = r.cards.indexWhere((c) => c != 'I');
      r.tap(bad);
      expect(r.autoHint, isFalse);
      r.tap(bad);
      expect(r.autoHint, isTrue);
      expect(r.cards[r.nextCard!], 'I');
      final before = r.totalWrong;
      expect(r.cards[r.hint()!], 'I');
      expect(r.totalWrong, before);
      expect(r.hintsUsed, 1);
    });

    test('已点掉的卡与完成后的点击不计错', () {
      final r = SentenceTapRound(items: _items);
      final i = r.cards.indexOf('I');
      expect(r.tap(i), isTrue);
      expect(r.tap(i), isFalse);
      expect(r.wrongInItem, 0);
    });

    test('数据过滤：缺中文、词数不合规、重复 id 跳过', () {
      final json = {
        'units': {
          'unit1': {
            'items': [
              {'id': '1', 'en': 'Nice to meet you.', 'zh': '很高兴认识你。'},
              {'id': '2', 'en': 'Hello!', 'zh': '你好！'},
              {'id': '3', 'en': 'I like red apples.', 'zh': ''},
              {'id': '1', 'en': 'We can share.', 'zh': '我们可以分享。'},
            ],
          },
        },
      };
      final out = sentenceTapItemsFromJson(json, 'unit1');
      expect(out.map((e) => e.id), ['1']);
      expect(sentenceTapItemsFromJson(json, 'unit9'), isEmpty);
    });

    test('sentence_tap.json：各单元句子合规、有中文意思、有语音', () {
      final data = jsonDecode(
        File('assets/data/pep/sentence_tap.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final audio = jsonDecode(
        File('assets/audio/audio_index.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (var u = 1; u <= 6; u++) {
        final items = sentenceTapItemsFromJson(data, 'unit$u', count: 99);
        // 第 1 单元带语音且不少于 3 个词的本单元句子只有 4 句（How are you? 等超出教材的句子已去掉，新句需补语音后再增）。
        expect(
          items.length,
          greaterThanOrEqualTo(u == 1 ? 4 : 5),
          reason: 'unit$u',
        );
        expect(
          items.map((e) => e.en.toLowerCase()).toSet().length,
          items.length,
          reason: 'unit$u 句子不重复',
        );
        for (final it in items) {
          // EN-T-459 S1：课本 p4 两句的音频待补登记 audio_index.json，暂用设备朗读兜底。
          if (_pendingAudio.contains(it.en)) continue;
          expect(audio.containsKey(it.en), isTrue, reason: it.en);
        }
      }
    });
  });

  testWidgets('点词成句：点掉一张后其余词卡位置不变（EN-T-406）', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SentenceTapPage(assetPath: _unit)),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const ValueKey('sentence-tap-zh')).evaluate().isNotEmpty) {
        break;
      }
    }
    await tester.pump(const Duration(seconds: 5));
    final data = jsonDecode(
      File('assets/data/pep/sentence_tap.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final byZh = {
      for (final i in sentenceTapItemsFromJson(data, 'unit1', count: 99))
        i.zh: i,
    };
    final zh = (tester.widget(
      find.byKey(const ValueKey('sentence-tap-zh')),
    ) as Text).data!;
    final words = byZh[zh]!.words;
    Finder card(String w) =>
        find.descendant(of: find.byType(EnOneRow), matching: find.text(w));
    final before = {
      for (final w in words.skip(1).toSet())
        w: tester.getTopLeft(card(w).first),
    };
    await tester.tap(card(words.first).first);
    await tester.pump(const Duration(seconds: 1));
    for (final w in words.skip(1).toSet()) {
      if (w == words.first) continue;
      expect(tester.getTopLeft(card(w).first), before[w], reason: '$w 位置不变');
    }
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('点词成句：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: SentenceTapPage(assetPath: _unit)),
      );
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find
            .byKey(const ValueKey('sentence-tap-zh'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('sentence-tap-zh')), findsOneWidget);
      expect(find.byIcon(Icons.touch_app), findsOneWidget, reason: '第一句要有手指教学');

      final data = jsonDecode(
        File('assets/data/pep/sentence_tap.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final all = sentenceTapItemsFromJson(data, 'unit1', count: 99);
      final byZh = {for (final i in all) i.zh: i};
      for (var n = 0; n < 5; n++) {
        final zh = (tester.widget(
          find.byKey(const ValueKey('sentence-tap-zh')),
        ) as Text).data!;
        final words = byZh[zh]!.words;
        for (var wi = 0; wi < words.length; wi++) {
          final w = words[wi];
          await tester.pump(const Duration(seconds: 4));
          // EN-T-406：点掉一张后其余词卡位置不变（点词不会点成相邻的词）。
          final before = {
            for (final t in words.sublist(wi).toSet())
              t: tester
                  .widgetList(find.text(t).hitTestable())
                  .map((x) => tester.getTopLeft(find.byWidget(x)))
                  .toList(),
          };
          final card = find.descendant(
            of: find.byType(EnOneRow),
            matching: find.text(w),
          );
          await tester.tap(card.hitTestable().first);
          await tester.pump(const Duration(seconds: 1));
          // 词卡之间的相对位置不变（整体可因上方已拼句子的高度变化平移）。
          Offset? shift;
          // 第一句有发光教学圈（描边加粗会让单张卡变大），不比对位置。
          for (final t in words.sublist(wi + 1).toSet()) {
            if (t == w || n == 0) continue;
            final after = tester
                .widgetList(find.text(t).hitTestable())
                .map((x) => tester.getTopLeft(find.byWidget(x)))
                .toList();
            expect(after.length, before[t]!.length, reason: '$t 数量变了');
            for (var j = 0; j < after.length; j++) {
              final d = after[j] - before[t]![j];
              shift ??= d;
              expect(d, shift, reason: '点 $w 后 $t 相对位置变了');
            }
          }
        }
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byKey(const ValueKey('sentence-tap-next')));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        if (find
            .byKey(const ValueKey('sentence-tap-result'))
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      expect(find.byKey(const ValueKey('sentence-tap-result')), findsOneWidget);
      // 结算页（EN-T-400）：套共通结算面板，学到的 5 句收在「这一局学到了什么」里。
      expect(find.byType(SettlementPanel), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget, reason: '看到乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets, reason: '看到星级');
      expect(find.textContaining('一组'), findsOneWidget, reason: '看到下一步');
      expect(find.text('回到课'), findsOneWidget);
      expect(find.text('这一局学到了什么'), findsOneWidget);
    });
  }
}
