import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';

const _kp = 'english.g3.v1.u01.k001';
final _now = DateTime.utc(2026, 12, 14, 12);

QuestionAttempt _a(bool ok, {bool hint = false, int i = 0}) => QuestionAttempt(
  questionId: 'q$i',
  knowledgePointId: _kp,
  levelId: 'use-1',
  correct: ok,
  answeredAt: _now,
  itemType: 'use',
  hintUsed: hint,
);

void main() {
  test('5 题全对且未用提示：发布 2★', () {
    final p = Progress(attempts: [for (var i = 0; i < 5; i++) _a(true, i: i)]);
    p.applyMastery(_now);
    expect(p.pendingAchievements.length, 1);
  });

  test('其中 2 题用过提示：剔除后不足 5 题，不发布', () {
    final p = Progress(
      attempts: [for (var i = 0; i < 5; i++) _a(true, hint: i < 2, i: i)],
    );
    p.applyMastery(_now);
    expect(p.pendingAchievements, isEmpty);
    expect(p.mastered, isEmpty);
  });

  test('提示题剔除后补满 5 题即发布', () {
    final p = Progress(
      attempts: [for (var i = 0; i < 7; i++) _a(true, hint: i < 2, i: i)],
    );
    p.applyMastery(_now);
    expect(p.pendingAchievements.length, 1);
  });

  test('hintUsed 随存档往返', () {
    final a = QuestionAttempt.fromJson(_a(true, hint: true).toJson());
    expect(a.hintUsed, isTrue);
    expect(QuestionAttempt.fromJson(_a(true).toJson()).hintUsed, isFalse);
  });
}
