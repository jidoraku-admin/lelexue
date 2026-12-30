import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/progress_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _k001 = 'chemistry.g9.v1.u02.k001';

void _masterLevel1(ChemistryScoring s, String kp) {
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    s.recordAnswer(
      knowledgePointId: kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 2, 1),
    );
  }
}

void _masterLevel2(ChemistryScoring s, String kp) {
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    s.recordAnswer(
      knowledgePointId: kp,
      level: 2,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 2, 1),
      questionId: 'q$i',
    );
  }
}

void main() {
  testWidgets('3★ 未掌握但 2★ 已达成：提示隔一天再答对复习题，判定不变', (tester) async {
    final s = ChemistryScoring(userId: UserId('u-progress-hint'));
    _masterLevel2(s, _k001);
    await tester.pumpWidget(MaterialApp(home: ProgressPage(scoring: s)));
    expect(s.isMastered(_k001, 3), isFalse);
    expect(find.text('3★ 迁移：未掌握（2★ 已达成，隔一天再答对一次复习题就掌握）'), findsOneWidget);
    expect(find.text('3★ 迁移：未掌握'), findsNWidgets(chemistryKnowledgePoints.length - 1));
  });

  final user = UserId('u-progress-1');

  test('isMastered 只在达到门槛后为真，且按知识点与等级区分', () {
    final s = ChemistryScoring(userId: user);
    expect(s.isMastered(_k001, 1), isFalse);
    _masterLevel1(s, _k001);
    expect(s.isMastered(_k001, 1), isTrue);
    expect(s.isMastered(_k001, 2), isFalse);
    expect(s.isMastered('chemistry.g9.v1.u02.k002', 1), isFalse);
  });

  test('进度页知识点覆盖第一至七单元全部 203 个知识点，ID 格式正确', () {
    expect(chemistryKnowledgePoints.length, 203);
    final ids = chemistryKnowledgePoints.map((k) => k.id).toSet();
    expect(ids.length, 203);
    for (final id in ids) {
      expect(
        RegExp(r'^chemistry\.g9\.v1\.u0[1-7]\.k0\d\d$').hasMatch(id),
        isTrue,
        reason: id,
      );
    }
  });

  testWidgets('进度页显示已掌握状态，3★ 与 1★、2★ 同样按掌握显示', (tester) async {
    final s = ChemistryScoring(userId: user);
    _masterLevel1(s, _k001);
    await tester.pumpWidget(MaterialApp(home: ProgressPage(scoring: s)));

    expect(find.textContaining('学习进度'), findsOneWidget);
    // 七个单元的标题都列出（走查：原来只列前两个单元）。
    for (final u in ['第一单元', '第二单元', '第三单元', '第四单元', '第五单元', '第六单元', '第七单元']) {
      expect(find.textContaining(u), findsOneWidget, reason: u);
    }
    expect(find.text('1★ 识别：已掌握'), findsOneWidget);
    expect(find.text('1★ 识别：未掌握'), findsNWidgets(chemistryKnowledgePoints.length - 1));
    expect(find.text('3★ 迁移：未掌握'), findsNWidgets(chemistryKnowledgePoints.length));
    expect(find.textContaining('不依据学习时长'), findsOneWidget);
    expect(find.text('这是虚拟实验，不替代课堂与实验室操作。'), findsOneWidget);
  });

  testWidgets('C1-07-b：掌握事件显示已掌握，他人与他科事件不计', (tester) async {
    MasteryChanged ev(int level, {UserId? u, SubjectCode? sub}) =>
        MasteryChanged(
          eventId: 'e-$level-${u?.value}-${sub?.name}',
          userId: u ?? user,
          subject: sub ?? SubjectCode.chemistry,
          knowledgePointId: _k001,
          level: level,
          achievedAt: DateTime.utc(2026, 12, 15),
        );
    final s = ChemistryScoring(userId: user);
    await tester.pumpWidget(
      MaterialApp(
        home: ProgressPage(
          scoring: s,
          masteryEvents: [
            ev(2),
            ev(1, u: UserId('other')),
            ev(1, sub: SubjectCode.math),
          ],
        ),
      ),
    );
    expect(find.text('2★ 应用：已掌握'), findsOneWidget);
    expect(find.text('1★ 识别：已掌握'), findsNothing);
  });

  testWidgets('入口中可从学习进度页回到同一份计分状态', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: user,
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('学习进度'));
    await tester.pumpAndSettle();
    expect(find.textContaining('学习进度'), findsWidgets);
    expect(find.text('第一单元 走进化学世界'), findsOneWidget);
    expect(find.text('1★ 识别：未掌握'), findsWidgets);
  });

  testWidgets('C1-07-b：入口从事件来源拉取掌握事件，来源报错时退回本地', (tester) async {
    MasteryChanged ev() => MasteryChanged(
      eventId: 'e-src',
      userId: user,
      subject: SubjectCode.chemistry,
      knowledgePointId: _k001,
      level: 2,
      achievedAt: DateTime.utc(2026, 12, 15),
    );
    Future<void> open(MasteryEventSource src) async {
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: user,
            subject: SubjectCode.chemistry,
            onExit: () {},
            masteryEvents: src,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.textContaining('学习进度').first);
      await tester.pumpAndSettle();
    }

    await open(() async => [ev()]);
    expect(find.text('2★ 应用：已掌握'), findsOneWidget);
    await open(() async => throw StateError('offline'));
    expect(find.text('2★ 应用：未掌握'), findsWidgets);
  });
}
