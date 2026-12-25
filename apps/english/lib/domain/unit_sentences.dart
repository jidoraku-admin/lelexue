/// 本单元重点句型（EN-T-453）：数据来自 assets/data/pep/unit_sentences.json，
/// 与 docs/data/english-pep-g3a-sentences.json 同内容；只含句型结构（___ 代替词汇），
/// 自写，不放课文原句与全文（决定 0003、0012）。
library;

import 'dart:convert';

/// 解析句型表，返回某单元（如 "Unit 1"）的句型；没有该单元返回空表。
List<String> parseUnitSentences(String raw, String unitCode) {
  final units = (jsonDecode(raw) as Map<String, dynamic>)['units'];
  final list = (units is Map ? units[unitCode] : null) as List?;
  return [for (final s in list ?? const []) s.toString()];
}

/// 「这个单元学了 N / M 课」：只说已学，不倒计时、不提落后、不排名。
String unitLearnedLabel(int learned, int total) => '这个单元学了 $learned / $total 课';
