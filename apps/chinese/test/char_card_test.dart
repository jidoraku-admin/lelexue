import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxIconButton;

import 'volume_paths.dart';

/// CH-73：一字一页生字卡。
UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

Widget _page(LessonLearn l, {void Function(String)? onSpeak}) => MaterialApp(
  home: LearnPage(lesson: l, onComplete: () {}, onSpeak: onSpeak),
);

/// CH-73：各单元逐步补卡；已有卡的单元须字段齐全、笔画数与笔顺条数一致。
/// CH-93-a 更正的字，笔顺待 CH-93-c 补齐。
const _noStrokesYet = {
  '孵', '吗', '睛', '嚼', '舍', '贞', '笋', '侦', // CH-93-a
  '硝', '危', '险', '势', '瓦', '帘', // CH-93 第 25 课新补
  '相', '案', '规', '则', '杏', '票', '挤', '争', '频', '勾', '挖', '油', // CH-95 第 4–6 课补卡
  '屋',
  '板',
  '准',
  '备',
  '等',
  '暴',
  '钻',
  '爬',
  '漂',
  '晒',
  '普',
  '式', // CH-95 第 8、11 课补卡
  '另', '及', '卷', '救', '命', '管', '刚', // CH-95 第 12 课补卡
  '亲', '祖', '羽', '翠', '蓝', '静', '悄', '吞', // CH-95 第 14 课补卡
  '盛', '耍', '使', '欠', '朝', // CH-95 第 15 课补卡
  '景', '淡', '浅', '底', '岩', '鹿', '划', '布', '茂', '密', '料', // CH-95 第 16 课补卡
  '灰', '跟', '壳', '院', '透', '除', '踩', // CH-95 第 17 课补卡
  '抽', '严', '挡', '坛', '显', '苍', '药', '材', '软', '刮', '捉', // CH-95 第 18 课补卡
  '孤', '饮', '欲', '琴', '柔', '感', '鸣', '塘', // CH-95 第 20、21 课补卡
  '虾', '昆', '仅', '荣', '枯', '态', '刺', '部', '秘', // CH-95 第 22 课补卡
  '念', '考', '试', '退', '努', '单', '留', '度', '奋', // CH-95 第 24 课补卡
  '夺', '秒', '睁', '眨', '瞪', '瞅', '怒', '眶', '呆', '睹', // CH-95 第 25 课补卡
  '恒',
  '圣',
  '萌',
  '妥',
  '轴',
  '阁',
  '培',
  '厘',
  '申',
  '介',
  '绍',
  '宗',
  '旨',
  '占',
  '乏',
  '螺',
  '螃',
  '蟹',
  '鲤',
  '鲫',
  '鲨', // CH-95 园地识字加油站补卡
  '磨',
  '萧',
  '促',
  '棕',
  '喇',
  '叭',
  '倍',
  '官',
  '委',
  '局',
  '搞',
  '矩',
  '丫',
  '希',
  '联',
  '系',
  '瘦',
  '罢',
  '碌',
  '粪',
  '辈',
  '眠',
  '扮',
  '裕',
  '构', // CH-95 识字表补卡
  '飘', '读', '热', '闹', '粗', '壮', '洁', '狂', '功', '互', '黄', // CH-95 补卡
  '少', '冲', '处', '角', // CH-95 蓝字多音字补卡
  '中', '答', '大', '担', // CH-95 蓝字多音字补卡（二）
  '记', '哩', // CH-95 补卡（三）
  '强', '应', '几', '还', '禁', // CH-95/CH-108 补卡
};

void _checkUnitCards(int unit, {required int expectChars}) {
  test('第 $unit 单元每个生字都有卡与开源笔顺', () {
    final u = UnitLearn.fromJson(
      jsonDecode(
        File('$testVolumeDir/chinese-learn-unit$unit.json').readAsStringSync(),
      ) as Map<String, dynamic>,
    );
    var n = 0;
    for (final l in u.lessons) {
      for (final s in l.screens.where((s) => s.type == 'char')) {
        final cards = l.cardsFor(s);
        expect(cards.length, s.chars.length, reason: '第 ${l.lesson} 课缺卡');
        for (final c in cards) {
          n++;
          expect(c.pinyin, isNotEmpty, reason: c.char);
          expect(c.radical, isNotEmpty, reason: c.char);
          expect(c.structure, isNotEmpty, reason: c.char);
          expect(c.meaning, isNotEmpty, reason: c.char);
          expect(c.words, isNotEmpty, reason: c.char);
          // CH-93-a：更正后的字暂无笔顺数据（CH-93-c 补），先不显示笔顺
          if (_noStrokesYet.contains(c.char)) {
            expect(c.hasStrokes, isFalse, reason: c.char);
            continue;
          }
          expect(c.hasStrokes, isTrue, reason: c.char);
          expect(c.strokes.length, c.strokeCount, reason: c.char);
        }
      }
    }
    expect(n, expectChars);
  });
}

void main() {
  _checkUnitCards(2, expectChars: 37);
  test('第一单元每个学习关生字都有卡，字段齐全', () {
    final unit = _learn();
    for (final l in unit.lessons) {
      for (final s in l.screens.where((s) => s.type == 'char')) {
        final cards = l.cardsFor(s);
        expect(cards.length, s.chars.length, reason: '第 ${l.lesson} 课缺卡');
        for (final c in cards) {
          expect(c.pinyin, isNotEmpty);
          expect(c.radical, isNotEmpty);
          expect(c.strokeCount, greaterThan(0));
          expect(c.structure, isNotEmpty);
          expect(c.meaning, isNotEmpty);
          expect(c.words, isNotEmpty, reason: c.char);
        }
      }
    }
  });

  test('第一单元每个生字都有开源笔顺，笔画条数与笔画数一致', () {
    final unit = _learn();
    var n = 0;
    for (final l in unit.lessons) {
      for (final s in l.screens.where((s) => s.type == 'char')) {
        for (final c in l.cardsFor(s)) {
          n++;
          expect(c.hasStrokes, isTrue, reason: c.char);
          expect(c.strokes.length, c.strokeCount, reason: c.char);
          for (final st in c.strokes) {
            expect(st.length, greaterThanOrEqualTo(2), reason: c.char);
          }
        }
      }
    }
    expect(n, greaterThan(0));
  });

  testWidgets('字屏一字一页，可翻字；有笔顺数据显示逐笔动画', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final l = _learn().forLesson(1)!;
    await t.pumpWidget(_page(l));
    await t.tap(find.byKey(const ValueKey('learn-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('char-card-pager')), findsOneWidget);
    expect(find.byKey(const ValueKey('char-card-strokes')), findsOneWidget);
    expect(find.byKey(const ValueKey('char-card-static')), findsNothing);
    expect(find.text('róng'), findsOneWidget);
    expect(find.text('第 1 / 5 个字'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('char-card-next')));
    await t.pumpAndSettle();
    expect(find.text('áng'), findsOneWidget);
    // 没有读音资源：喇叭置灰
    final speak = t.widget<LxIconButton>(
      find.byKey(const ValueKey('char-card-speak')),
    );
    expect(speak.onPressed, isNull);
  });

  testWidgets('缺笔顺数据回退静态大字', (t) async {
    final base = _learn().forLesson(1)!;
    final c = base.charCards['扬']!;
    final noStrokes = CharCard(
      char: c.char,
      pinyin: c.pinyin,
      radical: c.radical,
      radicalName: c.radicalName,
      strokeCount: c.strokeCount,
      structure: c.structure,
      meaning: c.meaning,
      words: c.words,
    );
    final l = LessonLearn(
      lesson: 1,
      title: base.title,
      screens: const [
        LearnScreen(type: 'char', text: '认字', chars: ['扬']),
      ],
      keyPoints: const ['x'],
      charCards: {'扬': noStrokes},
    );
    await t.pumpWidget(_page(l));
    expect(find.byKey(const ValueKey('char-card-static')), findsOneWidget);
    expect(find.byKey(const ValueKey('char-card-play')), findsNothing);
  });

  testWidgets('有读音回调时喇叭可点；有笔顺数据时显示逐笔动画', (t) async {
    final spoken = <String>[];
    final base = _learn().forLesson(1)!;
    final c = base.charCards['扬']!;
    final withStrokes = CharCard(
      char: c.char,
      pinyin: c.pinyin,
      radical: c.radical,
      radicalName: c.radicalName,
      strokeCount: c.strokeCount,
      structure: c.structure,
      meaning: c.meaning,
      words: c.words,
      strokes: const [
        [
          [100.0, 700.0],
          [500.0, 700.0],
        ],
        [
          [300.0, 800.0],
          [300.0, 100.0],
        ],
      ],
    );
    final l = LessonLearn(
      lesson: 1,
      title: base.title,
      screens: [
        const LearnScreen(type: 'char', text: '认字', chars: ['扬']),
      ],
      keyPoints: const ['x'],
      charCards: {'扬': withStrokes},
    );
    // 第 1 课现有情景图（CH-269），页面更高：用高视口，避免按钮落在屏外。
    t.view.physicalSize = const Size(800, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_page(l, onSpeak: spoken.add));
    expect(find.byKey(const ValueKey('char-card-strokes')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('char-card-play')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('char-card-speak')));
    expect(spoken, ['扬']);
  });

  testWidgets('没有卡数据的课仍显示原字列表，不报错', (t) async {
    final l = LessonLearn(
      lesson: 9,
      title: 't',
      screens: const [
        LearnScreen(type: 'char', text: '认字', chars: ['山']),
      ],
      keyPoints: const ['x'],
    );
    await t.pumpWidget(_page(l));
    expect(find.byKey(const ValueKey('char-card-pager')), findsNothing);
    expect(find.text('山'), findsOneWidget);
  });

  test('第 1～8 单元每个学习关生字都有卡和开源笔顺（CH-73 全册）', () {
    var n = 0;
    for (var u = 1; u <= 8; u++) {
      final unit = UnitLearn.fromJson(
        jsonDecode(
          File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
        ) as Map<String, dynamic>,
      );
      for (final l in unit.lessons) {
        for (final s in l.screens.where((s) => s.type == 'char')) {
          final cards = l.cardsFor(s);
          expect(cards.length, s.chars.length, reason: '第 ${l.lesson} 课缺卡');
          for (final c in cards) {
            n++;
            expect(c.pinyin, isNotEmpty, reason: c.char);
            expect(c.radical, isNotEmpty, reason: c.char);
            expect(c.meaning, isNotEmpty, reason: c.char);
            expect(c.words, isNotEmpty, reason: c.char);
            if (_noStrokesYet.contains(c.char)) continue; // CH-93-c 补
            expect(c.hasStrokes, isTrue, reason: c.char);
            expect(c.strokes.length, c.strokeCount, reason: c.char);
          }
        }
      }
    }
    expect(n, greaterThan(200));
  });
}
