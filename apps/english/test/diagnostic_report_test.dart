import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/diagnostic.dart';
import 'package:lelexue_english/domain/diagnostic_report.dart';

void main() {
  const result = DiagnosticResult(
    startBand: 1,
    answered: 4,
    stoppedEarly: false,
  );

  test('第一页给出起点与建议', () {
    final p = buildDiagnosticReportPage(
      result,
      bandNames: {0: '三年级上册', 1: '三年级下册'},
      nextTopic: 'Unit 1 Greetings',
      studySeconds: 185,
    );
    expect(p.where, '目前从「三年级下册」开始');
    expect(p.next, '接下来学：Unit 1 Greetings');
    expect(p.studyMinutes, 3);
    expect(p.answered, 4);
    expect(p.stoppedEarly, isFalse);
  });

  test('档位无映射时兜底，负时长归零', () {
    final p = buildDiagnosticReportPage(
      result,
      bandNames: {},
      nextTopic: 'x',
      studySeconds: -5,
    );
    expect(p.where, '目前从「第 2 档」开始');
    expect(p.studySeconds, 0);
  });

  test('中途停下时保留标记', () {
    final p = buildDiagnosticReportPage(
      const DiagnosticResult(startBand: 0, answered: 1, stoppedEarly: true),
      bandNames: {0: 'A'},
      nextTopic: 'B',
    );
    expect(p.stoppedEarly, isTrue);
  });
}
