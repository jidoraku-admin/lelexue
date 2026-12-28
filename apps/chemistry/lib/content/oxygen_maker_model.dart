import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// 简易供氧器试验（实践活动4）：反应仓、加湿仓、导管三处自选，试运行看气泡和漏气。
/// 课本只给任务，选项与结果是「一种可行做法」的示意。
String get oxygenMakerAssetPath =>
    chemistryAssetPath('data/chemistry_oxygen_maker.json');

class TrialOption {
  const TrialOption({
    required this.id,
    required this.label,
    required this.ok,
    required this.bubbles,
    required this.leak,
    required this.blocked,
    required this.note,
  });
  final String id;
  final String label;
  final bool ok;
  final int bubbles;
  final bool leak;
  final bool blocked;
  final String note;
}

class TrialSlot {
  const TrialSlot({
    required this.id,
    required this.title,
    required this.options,
  });
  final String id;
  final String title;
  final List<TrialOption> options;
}

class OxygenSpec {
  const OxygenSpec({
    required this.title,
    required this.knowledgePointId,
    required this.level,
    required this.slots,
    required this.explain,
    this.intro =
        '设计一个能持续供氧的简易供氧器：三处各选一种做法，点「试运行」看出气口的气泡，'
        '漏气或没气就回去改。（课本这个活动只给任务，这里是一种可行做法的示意，不是课本步骤。）',
    this.metricLabel = '出气口：',
    this.passText = '试运行成功！气泡稳定，没有漏气。',
    this.failText = '还有不合适的地方，回去改一改再试。',
    this.footer = '仅作教材活动示意，不在家自制；不涉及药品获取与用量。',
    this.learnedTitle = '简易供氧器',
    this.runLabel = '试运行',
  });
  final String intro;
  final String metricLabel;
  final String passText;
  final String failText;
  final String footer;
  final String learnedTitle;
  final String runLabel;
  final String title;
  final String knowledgePointId;
  final int level;
  final List<TrialSlot> slots;
  final String explain;
}

class OxygenRun {
  const OxygenRun({
    required this.passed,
    required this.bubbles,
    required this.lines,
  });

  /// 出气口气泡强度 0–3。
  final int bubbles;
  final bool passed;

  /// 每一处的结果：(选项, 是否合理)。
  final List<(TrialSlot, TrialOption)> lines;
}

OxygenRun runOxygenMaker(OxygenSpec s, Map<String, String> choice) {
  final lines = <(TrialSlot, TrialOption)>[];
  var bubbles = 0;
  var leak = false;
  var blocked = false;
  var ok = true;
  for (final slot in s.slots) {
    final o = slot.options.firstWhere((o) => o.id == choice[slot.id]);
    lines.add((slot, o));
    bubbles += o.bubbles;
    leak = leak || o.leak;
    blocked = blocked || o.blocked;
    ok = ok && o.ok;
  }
  final out = blocked
      ? 0
      : (leak ? (bubbles - 2).clamp(0, 3) : bubbles.clamp(0, 3));
  return OxygenRun(passed: ok, bubbles: out, lines: lines);
}

OxygenSpec parseOxygenMaker(String source) {
  final m = jsonDecode(source) as Map;
  final raw = m['slots'];
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('供氧器：slots 不能为空');
  }
  final slots = <TrialSlot>[];
  final slotIds = <String>{};
  for (final r in raw) {
    final sl = r as Map;
    final id = sl['id'] as String;
    if (!slotIds.add(id)) throw FormatException('供氧器：槽 id 重复 $id');
    final opts = <TrialOption>[];
    final ids = <String>{};
    for (final q in sl['options'] as List) {
      final o = q as Map;
      final oid = o['id'] as String;
      if (!ids.add(oid)) throw FormatException('供氧器：选项 id 重复 $oid');
      opts.add(
        TrialOption(
          id: oid,
          label: o['label'] as String,
          ok: o['ok'] as bool,
          bubbles: (o['bubbles'] ?? 0) as int,
          leak: (o['leak'] ?? false) as bool,
          blocked: (o['blocked'] ?? false) as bool,
          note: o['note'] as String,
        ),
      );
    }
    if (opts.length < 2 || !opts.any((o) => o.ok)) {
      throw FormatException('供氧器：槽 $id 至少 2 个选项且有合理选项');
    }
    slots.add(TrialSlot(id: id, title: sl['title'] as String, options: opts));
  }
  String opt(String k, String d) => (m[k] as String?) ?? d;
  final def = OxygenSpec(
    title: '',
    knowledgePointId: '',
    level: 0,
    slots: const [],
    explain: '',
  );
  return OxygenSpec(
    intro: opt('intro', def.intro),
    metricLabel: opt('metricLabel', def.metricLabel),
    passText: opt('passText', def.passText),
    failText: opt('failText', def.failText),
    footer: opt('footer', def.footer),
    learnedTitle: opt('learnedTitle', def.learnedTitle),
    runLabel: opt('runLabel', def.runLabel),
    title: m['title'] as String,
    knowledgePointId: m['knowledgePointId'] as String,
    level: m['level'] as int,
    slots: slots,
    explain: m['explain'] as String,
  );
}

Future<OxygenSpec> loadOxygenMaker(AssetBundle bundle) async =>
    parseOxygenMaker(await bundle.loadString(oxygenMakerAssetPath));

/// 其他「自选做法、试运行、看结果再改」的实践活动试验，数据在 `chemistry_trial_NAME.json`，
/// 与简易供氧器共用同一套模型和页面。
String trialAssetPath(String name) =>
    chemistryAssetPath('data/chemistry_trial_$name.json');

Future<OxygenSpec> loadTrial(AssetBundle bundle, String name) async =>
    parseOxygenMaker(await bundle.loadString(trialAssetPath(name)));
