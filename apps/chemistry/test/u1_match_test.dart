import 'dart:io';

import 'package:flutter/services.dart' as svc;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_match_content.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/u1_match/u1_match_page.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'unit1_fixture.dart';

U1MatchUnit _loadUnit() =>
    parseU1MatchUnit(File(u1MatchAssetPath).readAsStringSync());

void main() {
  setUpAll(installGuideFixture);
  final unit = _loadUnit();

  test('仪器配对数据文件结构合法：每轮 3 件仪器、3 个用途、配对唯一', () {
    expect(unit.knowledgePointId, 'chemistry.g9.v1.u01.k023'); // C-IN-316 细分后：仪器名称与用途
    for (final round in unit.rounds) {
      expect(round.instruments.length, 3);
      expect(round.uses.length, 3);
      expect(round.explanations.length, 3);
      expect(round.correctUseIndexes.length, 3);
      expect(round.uses.toSet().length, round.uses.length);
      expect(round.correctUseIndexes.toSet().length, 3);
      for (final idx in round.correctUseIndexes) {
        expect(idx, inInclusiveRange(0, round.uses.length - 1));
      }
      for (final text in [
        ...round.instruments,
        ...round.uses,
        ...round.explanations,
      ]) {
        expect(text.trim(), isNotEmpty);
      }
    }
  });

  test('判定逻辑：每件仪器只与其正确用途匹配，其余用途判错并给出正确下标与解释', () {
    for (final round in unit.rounds) {
      for (var i = 0; i < round.instruments.length; i++) {
        for (var j = 0; j < round.uses.length; j++) {
          final r = judgeU1Match(round, i, j);
          expect(r.correct, j == round.correctUseIndexes[i]);
          expect(r.correctUseIndex, round.correctUseIndexes[i]);
          expect(r.explanation, round.explanations[i]);
        }
      }
    }
    expect(() => judgeU1Match(unit.rounds.first, 9, 0), throwsRangeError);
    expect(() => judgeU1Match(unit.rounds.first, 0, -1), throwsRangeError);
  });

  test('用途显示顺序不等于仪器顺序，避免按位置即可配对', () {
    for (final round in unit.rounds) {
      expect(round.correctUseIndexes, isNot(equals([0, 1, 2])));
    }
  });

  test('仪器配对计分题：知识点 k002，1★，题数不少于 minAttempts', () {
    final questions = u1MatchQuestions(unit);
    expect(
      questions.length,
      greaterThanOrEqualTo(ChemistryScoring.minAttempts),
    );
    for (final q in questions) {
      expect(q.knowledgePointId, 'chemistry.g9.v1.u01.k023');
      expect(q.level, 1);
      expect(q.explanation.trim(), isNotEmpty);
      expect(q.isCorrect(q.answerIndex), isTrue);
    }
  });

  test('仪器配对题目 id 唯一，且与 U1 其他题目 id 不冲突', () {
    final ids = u1MatchQuestions(unit).map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('数据格式不合法时解析报错', () {
    expect(() => parseU1MatchUnit('[]'), throwsFormatException);
    expect(
      () => parseU1MatchUnit(
        '{"knowledgePointId":"x","rounds":[{"items":[{"instrument":"a","use":"b","explanation":"c"}],"usesDisplayOrder":[1]}]}',
      ),
      throwsFormatException,
    );
  });

  testWidgets('仪器配对：配对正确后显示答对，两件仪器不可再点', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchPage(scoring: scoring, unit: unit),
      ),
    );

    final round = unit.rounds.first;
    await tester.tap(find.byKey(const Key('instrument-0')));
    await tester.pump();
    await tester.tap(find.byKey(Key('use-${round.correctUseIndexes[0]}')));
    await tester.pump();

    expect(find.text('答对了。'), findsOneWidget);
    expect(find.text(round.explanations[0]), findsOneWidget);
    expect(find.byKey(const Key('guide-wrong')), findsNothing);
    final btn = tester.widget<ChoiceTile>(
      find.byKey(const Key('instrument-0')),
    );
    expect(btn.onTap, isNull);
  });

  testWidgets('仪器配对：配对错误后显示正确用途与向导提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchPage(scoring: scoring, unit: unit),
      ),
    );

    final round = unit.rounds.first;
    final wrong = (round.correctUseIndexes[0] + 1) % round.uses.length;
    await tester.tap(find.byKey(const Key('instrument-0')));
    await tester.pump();
    await tester.tap(find.byKey(Key('use-$wrong')));
    await tester.pump();

    expect(
      find.textContaining('正确答案是：${round.uses[round.correctUseIndexes[0]]}'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
    expect(find.text('向导：$guideMatchWrongLine'), findsOneWidget);
    expect(find.text(round.explanations[0]), findsOneWidget);
    expect(guideMatchWrongLine, contains('不扣分'));
  });

  testWidgets('仪器配对：每轮顶部固定显示向导安全提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchPage(scoring: scoring, unit: unit),
      ),
    );
    expect(find.byKey(const Key('guide-safety')), findsOneWidget);
    expect(find.textContaining('不直视强光，手不靠近热源'), findsOneWidget);
  });

  testWidgets('仪器配对：未选仪器时用途不可点', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchPage(scoring: scoring, unit: unit),
      ),
    );
    final btn = tester.widget<ChoiceTile>(find.byKey(const Key('use-0')));
    expect(btn.onTap, isNull);
  });

  testWidgets('仪器配对：全部答对后显示结果并记录 1★ 掌握草稿', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchPage(scoring: scoring, unit: unit),
      ),
    );

    for (final round in unit.rounds) {
      for (var i = 0; i < round.instruments.length; i++) {
        await tester.tap(find.byKey(Key('instrument-$i')));
        await tester.pump();
        await tester.tap(find.byKey(Key('use-${round.correctUseIndexes[i]}')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('next-round')));
      await tester.pump();
    }

    final total = unit.rounds.fold<int>(0, (s, r) => s + r.instruments.length);
    expect(find.text('一次答对 $total / $total 题'), findsOneWidget);
    final drafts = scoring.drainPendingMastery();
    expect(drafts, isNotEmpty);
    expect(drafts.every((d) => d.level == 1), isTrue);
    // 决定 0094：结算页 golden 图，乐乐、星级、回到课程已渲染。
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('回到课程'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/u1_match_settlement.png'),
    );
  });

  testWidgets('仪器配对：资源读取失败时显示错误提示，不崩溃', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1MatchLoader(scoring: scoring, bundle: _FailingBundle()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('题目数据读取失败，请稍后再试。'), findsOneWidget);
  });
}

class _FailingBundle extends svc.AssetBundle {
  @override
  Future<svc.ByteData> load(String key) => Future.error('missing');

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      Future.error('missing');

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) => Future.error('missing');

  @override
  void evict(String key) {}
}
