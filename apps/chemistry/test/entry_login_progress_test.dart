import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:lelexue_chemistry/slices/progress_page.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// C1-10-c：登录态（UserId）与学科进度键接入测试，覆盖 C1-10-a 与 C1-10-b 的衔接。
const _kp = 'chemistry.g9.v1.u02.k013';

ProgressKey _key(UserId u) =>
    ProgressKey(subject: SubjectCode.chemistry, userId: u, scope: 'progress');

Future<void> _seedMastered(ProgressStorage s, UserId u) async {
  final sc = ChemistryScoring(userId: u);
  for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
    sc.recordAnswer(
      knowledgePointId: _kp,
      level: 1,
      correct: true,
      answeredAt: DateTime.utc(2026, 12, 2, 1),
    );
  }
  await s.write(_key(u), jsonEncode(sc.toJson()));
}

Future<void> _openEntry(
  WidgetTester tester,
  UserId u,
  ProgressStorage storage,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        userId: u,
        subject: SubjectCode.chemistry,
        onExit: () {},
        storage: storage,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(find.text('学习进度'));
  await tester.pumpAndSettle();
}

void main() {
  final alice = UserId('u-login-a');
  final bob = UserId('u-login-b');

  testWidgets('登录用户进入入口后读取自己键下的进度', (tester) async {
    final storage = InMemoryProgressStorage();
    await _seedMastered(storage, alice);
    await _openEntry(tester, alice, storage);
    expect(find.text('1★ 识别：已掌握'), findsOneWidget);
  });

  testWidgets('换另一个用户登录，看不到前一个用户的进度', (tester) async {
    final storage = InMemoryProgressStorage();
    await _seedMastered(storage, alice);
    await _openEntry(tester, bob, storage);
    expect(find.text('1★ 识别：已掌握'), findsNothing);
    expect(find.text('1★ 识别：未掌握'), findsNWidgets(chemistryKnowledgePoints.length));
  });

  testWidgets('未登录过的用户读不到任何记录时按空进度进入', (tester) async {
    final storage = InMemoryProgressStorage();
    expect(await storage.read(_key(bob)), isNull);
    await _openEntry(tester, bob, storage);
    expect(find.text('1★ 识别：未掌握'), findsNWidgets(chemistryKnowledgePoints.length));
  });
}
