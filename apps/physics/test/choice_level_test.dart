import 'support/lamp_texts_fixture.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

const _loader = ChoiceLevelLoader();

String _level({Object? answer = 1, List<String>? options, String type = 'choice'}) =>
    jsonEncode({
      'id': 't',
      'type': type,
      'title': '测试关',
      'texts': {
        'progress': '第 {n} / {total} 题',
        'next': '下一题',
        'summary': '本关结束：答对 {correct} / {total}',
        'goLearn': '先去学',
        'story': '看回声故事',
        'backToLearn': '回到学习',
        'hint': '先想：题目问的是什么量？',
        'learnedAll': '本次学会了：这一组的题都一次做对。',
        'learnedRequeued': '本次学会了：{n} 道题再做一次后掌握。',
        'streak': '最多连对 {n} 题，真棒！',
      },
      'feedback': {'correct': '对', 'wrong': '再想想'},
      'questions': [
        {
          'prompt': '题',
          'options': options ?? ['甲', '乙'],
          'answer': answer,
        },
      ],
    });

void main() {
  group('登记表与全部关卡文件（新增数据文件会自动纳入本检查）', () {
    final index =
        _loader.parseIndex(File('assets/pep/g8a/data/levels.json').readAsStringSync());

    test('登记表非空，每条的文件存在且能解析', () {
      expect(index, isNotEmpty);
      for (final entry in index) {
        final file = File(entry.asset);
        expect(file.existsSync(), isTrue, reason: entry.asset);
        final level = _loader.parseLevel(file.readAsStringSync());
        expect(level.id, entry.id, reason: '登记 id 与文件 id 须一致');
        expect(level.questions.length, greaterThanOrEqualTo(5),
            reason: '${entry.id}：1★ 判定至少 5 题');
      }
    });

    test('第二章概念关数据：5 题，判题只认正确选项', () {
      final entry = index.firstWhere((e) => e.id == 'ch02-sound-concept');
      final level = _loader.parseLevel(File(entry.asset).readAsStringSync());
      expect(level.questions.length, 5);
      final q = level.questions.first;
      for (var i = 0; i < q.options.length; i++) {
        expect(q.judge(i), i == q.correctIndex);
      }
    });
  });

  group('格式错误时报出具体字段', () {
    test('正确格式可以解析', () {
      final level = _loader.parseLevel(_level());
      final q = level.questions.single;
      expect(q.options.toSet(), {'甲', '乙'});
      expect(q.options[q.correctIndex], '乙'); // 选项洗牌后按文字核对
      expect(level.wrongFeedback, '再想想');
    });

    test('answer 越界或不是整数', () {
      expect(() => _loader.parseLevel(_level(answer: 2)),
          throwsA(isA<LevelFormatException>()));
      expect(() => _loader.parseLevel(_level(answer: '1')),
          throwsA(isA<LevelFormatException>()));
    });

    test('选项少于 2 项或有重复', () {
      expect(() => _loader.parseLevel(_level(options: ['甲'], answer: 0)),
          throwsA(isA<LevelFormatException>()));
      expect(() => _loader.parseLevel(_level(options: ['甲', '甲'])),
          throwsA(isA<LevelFormatException>()));
    });

    test('type 不是 choice', () {
      expect(() => _loader.parseLevel(_level(type: 'numeric')),
          throwsA(isA<LevelFormatException>()));
    });

    test('登记表 id 重复', () {
      final dup = jsonEncode({
        'levels': [
          {'id': 'a', 'entryLabel': 'A', 'asset': 'a.json'},
          {'id': 'a', 'entryLabel': 'B', 'asset': 'b.json'},
        ],
      });
      expect(() => _loader.parseIndex(dup),
          throwsA(isA<LevelFormatException>()));
    });
  });

  group('页面', () {
    testWidgets('按登记表加载数据关卡，打开后答对第一题', (tester) async {
      // PH-IN-43：第二章入口已改接重做游戏，原独立选择关入口隐藏，页面直接打开。
      final index = _loader.parseIndex(
          File('assets/pep/g8a/data/levels.json').readAsStringSync());
      final entry = index.firstWhere((e) => e.id == 'ch02-sound-concept');
      final level = _loader.parseLevel(File(entry.asset).readAsStringSync());
      await tester.pumpWidget(MaterialApp(
          home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceLevelPage), findsOneWidget);
      expect(find.textContaining('第 1 / 5 题'), findsWidgets); // 页头一处，题卡进度一处

      // 选项按题 id 洗牌（PH-IN-62），点正确选项的当前下标。
      await tester.tap(
          find.byKey(Key('choice-option-${level.questions.first.correctIndex}')));
      await tester.pump();
      expect(find.textContaining('回答正确'), findsOneWidget);
    });

    testWidgets('选错给出追问，且只能作答一次', (tester) async {
      final level = _loader.parseLevel(_level());
      await tester.pumpWidget(MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)));
      final wrong = 1 - level.questions.single.correctIndex;
      await tester.tap(find.byKey(Key('choice-option-$wrong')));
      await tester.pump();
      expect(find.textContaining('再想想'), findsOneWidget);
      // 答错：选的那项标 ✗，同时在正确答案上标 ✓，并写出正确答案。
      expect(find.text('✗'), findsOneWidget);
      expect(find.text('✓'), findsOneWidget);
      expect(find.textContaining('正确答案：'), findsOneWidget);

      await tester.tap(find.byKey(Key('choice-option-${1 - wrong}')),
          warnIfMissed: false);
      await tester.pump();
      expect(find.text('对'), findsNothing);

      await tester.tap(find.text('我知道了'));
      await tester.pump();
      expect(find.text('一次答对 0 / 1 题'), findsOneWidget);
    });
  });
}
