import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// 一条素材署名：科目、素材名、来源、许可、署名，可选链接。
/// 数据在 assets/about/attributions.json，学科线程以后只需往对应科目列表加数据。
class AttributionEntry {
  const AttributionEntry({
    required this.subject,
    required this.title,
    required this.source,
    required this.license,
    required this.credit,
    this.url,
  });

  final String subject;
  final String title;
  final String source;
  final String license;
  final String credit;
  final String? url;

  /// [subject] 取自所在科目列表的键；条目内没有 subject 字段。
  factory AttributionEntry.fromJson(String subject, Map<String, dynamic> j) {
    String req(String k) {
      final v = j[k];
      if (v is! String || v.trim().isEmpty) {
        throw FormatException('署名条目缺少必填字段 $k（$subject）：$j');
      }
      return v;
    }

    final u = j['url'];
    return AttributionEntry(
      subject: subject,
      title: req('title'),
      source: req('source'),
      license: req('license'),
      credit: req('credit'),
      url: (u is String && u.trim().isNotEmpty) ? u : null,
    );
  }
}

/// 展示顺序：共通在前，其后五个学科。
const List<String> kAttributionSubjects = ['共通', '英语', '数学', '语文', '物理', '化学'];

const String kAttributionsAsset = 'packages/shared/assets/about/attributions.json';

/// 解析 JSON 文本：{"语文": [ {title, source, license, credit, url?}, ... ], ...}。
/// 返回按 [kAttributionSubjects] 排序的 科目 → 条目（科目无素材时为空列表）。
Map<String, List<AttributionEntry>> parseAttributions(String jsonText) {
  final root = json.decode(jsonText);
  if (root is! Map<String, dynamic>) {
    throw const FormatException('attributions.json 顶层必须是对象');
  }
  final out = <String, List<AttributionEntry>>{
    for (final s in kAttributionSubjects) s: <AttributionEntry>[],
  };
  for (final e in root.entries) {
    if (!out.containsKey(e.key)) {
      throw FormatException('未知科目：${e.key}');
    }
    final list = e.value;
    if (list is! List) {
      throw FormatException('科目 ${e.key} 的值必须是列表');
    }
    for (final item in list) {
      out[e.key]!.add(
        AttributionEntry.fromJson(e.key, item as Map<String, dynamic>),
      );
    }
  }
  return out;
}

Future<Map<String, List<AttributionEntry>>> loadAttributions() async =>
    parseAttributions(await rootBundle.loadString(kAttributionsAsset));
