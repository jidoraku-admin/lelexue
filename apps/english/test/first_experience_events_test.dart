import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/analytics.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/diagnostic.dart';
import 'package:lelexue_english/domain/first_experience_events.dart';
import 'package:lelexue_english/domain/first_outpost.dart';

final _at = DateTime.utc(2026, 12, 5, 9);

FirstOutpostSession _session() => FirstOutpostSession(
  ChooseQuestion(
    id: 'q1',
    stem: 's',
    options: const ['cat', 'dog'],
    answerIndex: 0,
    explanation: '',
  ),
);

void main() {
  test('诊断完成事件只含起始档、题数与是否中途停下', () {
    final e = diagnosticCompleteEvent(
      const DiagnosticResult(startBand: 1, answered: 6, stoppedEarly: true),
      at: _at,
      unitCode: 'Unit 1',
    );
    expect(e.type, AnalyticsEventType.diagnosticComplete);
    expect(e.type.wireName, 'diagnostic_complete');
    expect(e.props, {'startBand': 1, 'answered': 6, 'stoppedEarly': true});
    expect(e.unitCode, 'Unit 1');
  });

  test('首个据点点亮后生成事件，含尝试次数与是否在预算内', () {
    final s = _session()..submit(0, seconds: 40);
    final e = firstOutpostCompleteEvent(s, at: _at)!;
    expect(e.type.wireName, 'first_outpost_complete');
    expect(e.props, {
      'attempts': 1,
      'elapsedSeconds': 40,
      'withinBudget': true,
    });
  });

  test('超过 5 分钟完成：withinBudget 为 false', () {
    final s = _session()..submit(0, seconds: firstOutpostBudgetSeconds + 1);
    expect(firstOutpostCompleteEvent(s, at: _at)!.props['withinBudget'], false);
  });

  test('未点亮不上报', () {
    final s = _session()..submit(1, seconds: 5);
    expect(firstOutpostCompleteEvent(s, at: _at), isNull);
  });

  test('事件 JSON 往返一致', () {
    final e = diagnosticCompleteEvent(
      const DiagnosticResult(startBand: 0, answered: 4, stoppedEarly: false),
      at: _at,
    );
    final back = AnalyticsEvent.fromJson(e.toJson());
    expect(back.type, e.type);
    expect(back.props, e.props);
  });
}
