// CH-90 第四批：汉字工坊与拼一拼（工坊桥）的冒烟测试（390、1280 宽）：能打开、不空白，并玩到结算。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/workshop_bridge_page.dart';
import 'package:lelexue_chinese/ui/workshop_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

ChineseUnitData _unit() => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _expectNotBlank(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .where(
        (t) => (t.data ?? t.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
      );
  expect(texts, isNotEmpty, reason: '整屏没有任何文字');
  final taps = find.byWidgetPredicate(
    (w) => w is InkWell || w is GestureDetector || w is Draggable,
  );
  expect(taps, findsWidgets, reason: '没有任何可操作控件');
}

Widget _workshop() => WorkshopPage(
  lessonTitle: '第 1 课',
  config: buildRadicalPickConfig(_unit(), (_) {}, lesson: 1, sound: false),
);

// CH-109：教材无偏旁讲法，学页数据不再带 workshopQuestion；工坊桥页仍保留，用内联数据冒烟。
Widget _bridge() {
  final c = _learn().lessons
      .expand((l) => l.charCards.values)
      .firstWhere((c) => c.char == '扬');
  return WorkshopBridgePage(
    card: CharCard.fromJson('扬', {
      'pinyin': c.pinyin,
      'radical': c.radical,
      'strokeCount': c.strokeCount,
      'structure': c.structure,
      'meaning': c.meaning,
      'words': c.words,
      'workshopQuestion': {
        'radical': '扌',
        'options': ['扬', '墙', '绒'],
        'reason': '提手旁表示手的动作。',
      },
    }),
  );
}

void _size(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final e in _sizes.entries) {
    testWidgets('汉字工坊 @${e.key} 能打开且不空白', (tester) async {
      _size(tester, e.value);
      await tester.pumpWidget(MaterialApp(home: _workshop()));
      await tester.pump();
      _expectNotBlank(tester);
    });

    testWidgets('拼一拼 @${e.key} 能打开且不空白', (tester) async {
      _size(tester, e.value);
      await tester.pumpWidget(MaterialApp(home: _bridge()));
      await tester.pump();
      _expectNotBlank(tester);
    });

    testWidgets('汉字工坊 @${e.key} 玩到道理结算', (tester) async {
      _size(tester, e.value);
      await tester.pumpWidget(MaterialApp(home: _workshop()));
      await tester.tap(find.byKey(const ValueKey('tier-standard')));
      await tester.pumpAndSettle();
      var guard = 0;
      while (find
              .byKey(const ValueKey('workshop-principle'))
              .evaluate()
              .isEmpty &&
          guard++ < 50) {
        final w = tester.widget<Text>(
          find.byKey(const ValueKey('workshop-radical')),
        );
        final key = _unit()
            .cardsOfLesson(1)
            .where((c) => c.radical == w.data)
            .map((c) => ValueKey('workshop-option-${c.id}'))
            .firstWhere((k) => find.byKey(k).evaluate().isNotEmpty);
        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('workshop-principle')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('拼一拼 @${e.key} 拼对后显示字理', (tester) async {
      _size(tester, e.value);
      await tester.pumpWidget(MaterialApp(home: _bridge()));
      await tester.tap(find.byKey(const ValueKey('bridge-option-扬')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('bridge-reason')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
