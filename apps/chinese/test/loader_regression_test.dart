// CH-12-b：加载层参数化后的回归（0025 第 2 条）。
// 经 loadUnitData(1) 加载的第 1 单元数据，生成 CH-04 至 CH-10 各玩法配置，行为与直接解析数据文件一致。

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ChineseUnitData loaded;
  late ChineseUnitData direct;

  setUpAll(() async {
    loaded = await loadUnitData(1);
    direct = ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  void noop(dynamic r) {}

  test('字与拼音配对（CH-04）：配对一致', () {
    final a = buildMatchConfig(loaded, noop).pairs;
    final b = buildMatchConfig(direct, noop).pairs;
    expect(a, isNotEmpty);
    expect(
      [for (final p in a) (p.$1.id, p.$1.prompt, p.$2.prompt)],
      [for (final p in b) (p.$1.id, p.$1.prompt, p.$2.prompt)],
    );
  });

  test('偏旁选字（CH-05）：同一随机种子下题目一致', () {
    final a = buildRadicalPickQuestions(loaded, random: Random(3));
    final b = buildRadicalPickQuestions(direct, random: Random(3));
    expect(a, isNotEmpty);
    String key(q) =>
        '${q.radical}|${q.answer.id}|${q.options.map((o) => o.id).join(",")}';
    expect(a.map(key).toList(), b.map(key).toList());
  });

  test('句中选词（CH-06）与举一反三（CH-08）：题目、选项与答案一致', () {
    for (final build in [buildSentenceFillConfig, buildTransferConfig]) {
      final a = build(loaded, noop).questions;
      final b = build(direct, noop).questions;
      expect(a, isNotEmpty);
      String key(q) =>
          '${q.id}|${q.sentence}|${q.options.map((o) => o.prompt).join(",")}|${q.answer.prompt}';
      expect(a.map(key).toList(), b.map(key).toList());
    }
  });

  test('限时选择（CH-09）与出牌：目标、干扰项、手牌一致', () {
    final fa = buildFallingConfig(loaded, noop);
    final fb = buildFallingConfig(direct, noop);
    expect(fa.targets.map((e) => e.id), fb.targets.map((e) => e.id));
    expect(fa.distractors.map((e) => e.id), fb.distractors.map((e) => e.id));
    final ca = buildCardPlayConfig(loaded, noop);
    final cb = buildCardPlayConfig(direct, noop);
    expect(ca.hand.map((e) => e.item.id), cb.hand.map((e) => e.item.id));
    expect(ca.startCard.attribute, cb.startCard.attribute);
  });

  test('词语接龙（CH-07）：经加载层读取的题目非空', () async {
    final rounds = await loadWordChainRounds(1);
    expect(rounds, isNotEmpty);
  });
}
