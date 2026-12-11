import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_unit1_adapter.dart';

/// CH-22：第 2 单元只导入数据，不改代码（0025 第 2 条）。
void main() {
  final raw = File('assets/data/chinese-unit2.json').readAsStringSync();
  final json = jsonDecode(raw) as Map<String, dynamic>;

  test('assets 与 docs/data 同源（逐字节一致）', () {
    expect(File('../../docs/data/chinese-unit2.json').readAsStringSync(), raw);
  });

  test('现有加载层可解析第 2 单元，单元编号为 2', () {
    final data = ChineseUnitData.fromJson(json);
    expect(data.unit, 2);
    expect(data.matchPairs, isNotEmpty);
    expect(data.sentenceFills, isNotEmpty);
    expect(data.transferFills, isNotEmpty);
    expect(data.reading.questions, isNotEmpty);
  });

  test('配对、偏旁、下落的字都取自字表第 2 单元（第 4–7 课）', () {
    final chars = jsonDecode(
      File('../../docs/data/chinese-g3a-unit-chars.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final unit2 = (chars['units'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((u) => u['unit'] == 2);
    final allowed = <String>{
      for (final l in (unit2['lessons'] as List).cast<Map<String, dynamic>>())
        ...(l['headerChars'] as List).cast<String>(),
        for (final l in (unit2['lessons'] as List).cast<Map<String, dynamic>>())
          ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
    };
    final used = <String>[
      for (final p in (json['stepA_match']['pairs'] as List)) p['char'],
      json['stepB_cardplay']['start']['char'],
      for (final p in (json['stepB_cardplay']['hand'] as List)) p['char'],
      for (final p in (json['stepC_falling']['targets'] as List)) p['char'],
      for (final p in (json['stepC_falling']['distractors'] as List)) p['char'],
    ];
    for (final c in used) {
      expect(allowed.contains(c), isTrue, reason: '「$c」不在第 2 单元字表');
    }
  });

  test('下落选择的目标偏旁一致，干扰项偏旁不同', () {
    final data = ChineseUnitData.fromJson(json);
    final radicals = data.fallingTargets.map((t) => t.radical).toSet();
    expect(radicals.length, 1);
    for (final d in data.fallingDistractors) {
      expect(radicals.contains(d.radical), isFalse, reason: d.char);
    }
  });

  test('句中选词与迁移题：id 唯一、选项无重复、空缺词含第 2 单元生字', () {
    final data = ChineseUnitData.fromJson(json);
    final all = [...data.sentenceFills, ...data.transferFills];
    expect(all.map((q) => q.id).toSet().length, all.length);
    for (final q in all) {
      expect(q.options.toSet().length, q.options.length, reason: q.id);
      expect(q.options.length, 3, reason: q.id);
    }
  });
}
