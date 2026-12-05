import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/log_safety.dart';

void main() {
  test('非白名单字段被丢弃', () {
    final r = sanitizeLogRecord({
      'level': 'error',
      'studentName': '小明',
      'answer': 'apple',
      'count': 3,
      'code': null,
    });
    expect(r, {'level': 'error', 'count': 3});
    expect(droppedFields({'level': 'x', 'studentName': 'a'}), ['studentName']);
  });

  test('字符串值脱敏邮箱与长数字', () {
    final r = sanitizeLogRecord({'event': 'fail a@b.com 13812345678'});
    expect(r['event'], 'fail [email] [num]');
  });

  test('告警规则', () {
    const rule = AlertRule();
    expect(rule.shouldAlert(errors: 5, total: 10), isFalse);
    expect(rule.shouldAlert(errors: 2, total: 20), isTrue);
    expect(rule.shouldAlert(errors: 1, total: 20), isFalse);
    expect(rule.shouldAlert(errors: 0, total: 0), isFalse);
  });
}
