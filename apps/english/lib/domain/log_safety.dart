/// 监控日志脱敏与告警规则（WBS 24.2，英语-97）。
///
/// 依据：CLAUDE.md「学生数据只由私有化部署的模型处理」；WBS 24.2
/// 「学生数据不进第三方日志」。纯逻辑：只允许白名单字段进入日志，
/// 其余字段一律丢弃；自由文本中的邮箱、长数字串被替换。
library;

/// 允许写入日志的字段。只放技术信息与匿名计数，不放学生内容。
const Set<String> logFieldWhitelist = {
  'level',
  'module',
  'event',
  'code',
  'durationMs',
  'count',
  'appVersion',
  'platform',
};

final RegExp _email = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');
final RegExp _longDigits = RegExp(r'\d{7,}');

/// 替换自由文本中的邮箱与 7 位以上数字串（手机号、证件号等）。
String scrubText(String s) =>
    s.replaceAll(_email, '[email]').replaceAll(_longDigits, '[num]');

/// 生成可交给第三方日志服务的记录：非白名单字段丢弃，字符串值脱敏。
Map<String, Object> sanitizeLogRecord(Map<String, Object?> raw) {
  final out = <String, Object>{};
  raw.forEach((k, v) {
    if (v == null || !logFieldWhitelist.contains(k)) return;
    out[k] = v is String ? scrubText(v) : v;
  });
  return out;
}

/// 返回被丢弃的字段名，供自检与开发期提示。
List<String> droppedFields(Map<String, Object?> raw) => [
  for (final k in raw.keys)
    if (!logFieldWhitelist.contains(k)) k,
];

/// 告警规则：错误率超过阈值且样本足够时告警。
class AlertRule {
  const AlertRule({this.maxErrorRate = 0.05, this.minSamples = 20});
  final double maxErrorRate;
  final int minSamples;

  bool shouldAlert({required int errors, required int total}) {
    if (total < minSamples || total <= 0) return false;
    return errors / total > maxErrorRate;
  }
}
