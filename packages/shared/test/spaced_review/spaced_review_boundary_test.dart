// S-40-d 验收：判定与调度边界（0031 第 2 条：判定在数据平台，调度在学科内）。
// 验证调度结果不含星级判定；通过与否只影响间隔，不产生 3★；物理已接入共通调度。
import 'dart:io';

import 'package:shared/spaced_review/spaced_review.dart';
import 'package:test/test.dart';

void main() {
  final scheduler = DefaultSpacedReviewScheduler();

  test('调度记录只含调度字段，不含星级或判定结论', () {
    final r = scheduler.register(
        knowledgePointId: 'kp', masteredOn: DateTime(2026, 12, 11));
    expect(r.toJson().keys.toSet(),
        {'knowledgePointId', 'dueDay', 'intervalIndex', 'wrongCount'});
  });

  test('连续通过到最后间隔仍只是调度，不改变记录字段集合', () {
    var r = scheduler.register(
        knowledgePointId: 'kp', masteredOn: DateTime(2026, 12, 11));
    var day = DateTime(2026, 12, 12);
    for (var i = 0; i < 6; i++) {
      r = scheduler.recordReview(schedule: r, correct: 5, total: 5, today: day);
      day = r.dueDay;
    }
    expect(r.intervalIndex, scheduler.params.intervalDays.length - 1);
    expect(r.toJson().keys.length, 4);
  });

  test('调度源码不引用星级、MasteryChanged 或判定', () {
    final src = File('lib/spaced_review/spaced_review.dart').readAsStringSync();
    final code = src
        .split('\n')
        .where((l) => !l.trimLeft().startsWith('//'))
        .join('\n');
    for (final word in ['star', 'Star', 'MasteryChanged', 'MasteryEvaluator']) {
      expect(code.contains(word), isFalse, reason: word);
    }
  });

  test('物理学科复习调度调用共通接口，未自带间隔规则', () {
    final f = File('../../apps/physics/lib/review/review_schedule_book.dart');
    final src = f.readAsStringSync();
    expect(src.contains('package:shared/spaced_review/spaced_review.dart'), isTrue);
    expect(src.contains('DefaultSpacedReviewScheduler'), isTrue);
    expect(RegExp(r'\[\s*1\s*,\s*3\s*,\s*7\s*,\s*15\s*\]').hasMatch(src), isFalse);
  });
}
