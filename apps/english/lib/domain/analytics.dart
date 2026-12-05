// 埋点事件（features §13）。纯领域定义，不依赖存储与界面。
//
// 规则：事件属性只放 ID、计数与结果，不放姓名、照片或语音原始录音。
// 属性键必须在 [analyticsPropKeys] 白名单内，否则构造时报错。

enum AnalyticsEventType {
  /// 每次进入应用。
  login('login'),

  /// 每次提交练习（关卡结算，复习关也算一次）。
  practiceSubmit('practice_submit'),

  /// 每次单元验收提交。
  acceptanceSubmit('acceptance_submit'),

  /// 每次复习完成（复习关结算）。
  reviewComplete('review_complete'),

  /// 当天任务全部完成。每日学习计划尚未开发，暂无触发点。
  dailyPlanComplete('daily_plan_complete'),

  /// 补救练习完成（关卡补救或验收补救）。
  remediationComplete('remediation_complete'),

  /// 入门诊断完成（WBS 20.3）。只含起始档、作答题数与是否中途停下。
  diagnosticComplete('diagnostic_complete'),

  /// 首个据点完成（WBS 20.3）。只含尝试次数、用时与是否在 5 分钟内。
  firstOutpostComplete('first_outpost_complete');

  const AnalyticsEventType(this.wireName);

  /// 写入本地队列与上报时使用的稳定名称，不随枚举名变化。
  final String wireName;

  static AnalyticsEventType fromWireName(String name) =>
      values.firstWhere((t) => t.wireName == name);
}

/// 允许出现在事件属性中的键。
const analyticsPropKeys = <String>{
  'levelId',
  'source',
  'questions',
  'correct',
  'total',
  'passed',
  'startBand',
  'answered',
  'stoppedEarly',
  'attempts',
  'elapsedSeconds',
  'withinBudget',
};

class AnalyticsEvent {
  AnalyticsEvent({
    required this.type,
    required this.occurredAt,
    this.unitCode,
    Map<String, Object> props = const {},
  }) : props = Map.unmodifiable(props) {
    final bad = this.props.keys.where((k) => !analyticsPropKeys.contains(k));
    if (bad.isNotEmpty) {
      throw ArgumentError('埋点属性不在白名单内：${bad.join(', ')}');
    }
  }

  final AnalyticsEventType type;
  final DateTime occurredAt;

  /// 单元代码（如 "Unit 1"）。登录等与单元无关的事件为 null。
  final String? unitCode;

  /// 事件属性：只含白名单内的键，值为字符串、数字或布尔。
  final Map<String, Object> props;

  Map<String, dynamic> toJson() => {
    'type': type.wireName,
    'occurredAt': occurredAt.toUtc().toIso8601String(),
    if (unitCode != null) 'unitCode': unitCode,
    'props': props,
  };

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) => AnalyticsEvent(
    type: AnalyticsEventType.fromWireName(json['type'] as String),
    occurredAt: DateTime.parse(json['occurredAt'] as String),
    unitCode: json['unitCode'] as String?,
    props: Map<String, Object>.from(json['props'] as Map),
  );
}
