/// 首次体验事件（WBS 20.3，英语-105）：诊断完成、首个据点完成。
///
/// 事件属性只放计数与结果，不放姓名或作答内容（见 analytics.dart 白名单）。
/// 发送端接入数据平台属 WBS 20.4，本文件只负责构造事件。
library;

import 'analytics.dart';
import 'diagnostic.dart';
import 'first_outpost.dart';

/// 诊断完成事件。
AnalyticsEvent diagnosticCompleteEvent(
  DiagnosticResult result, {
  required DateTime at,
  String? unitCode,
}) => AnalyticsEvent(
  type: AnalyticsEventType.diagnosticComplete,
  occurredAt: at,
  unitCode: unitCode,
  props: {
    'startBand': result.startBand,
    'answered': result.answered,
    'stoppedEarly': result.stoppedEarly,
  },
);

/// 首个据点完成事件。会话未点亮时返回 null（未完成不上报）。
AnalyticsEvent? firstOutpostCompleteEvent(
  FirstOutpostSession session, {
  required DateTime at,
  String? unitCode,
}) {
  if (!session.lit) return null;
  return AnalyticsEvent(
    type: AnalyticsEventType.firstOutpostComplete,
    occurredAt: at,
    unitCode: unitCode,
    props: {
      'attempts': session.attempts,
      'elapsedSeconds': session.elapsedSeconds,
      'withinBudget': session.withinBudget,
    },
  );
}
