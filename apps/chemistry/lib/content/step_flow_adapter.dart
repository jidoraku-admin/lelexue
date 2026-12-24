import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';
import 'lab_bench_model.dart';
import 'option_shuffle.dart';
import 'sort_loader.dart';

/// C-R5 排序改步骤执行：把排序题适配成 C-R2 实验台题（复用 LabBenchPage / LabBenchMachine）。
/// 数据按排序题 id 索引，不改原排序数据；原 SortPage 保留作回退。
String get stepFlowAssetPath =>
    chemistryAssetPath('data/chemistry_step_flow.json');

class StepFlowStep {
  const StepFlowStep({
    required this.action,
    required this.state,
    required this.consequence,
  });
  final String action;

  /// 做对后台面状态。
  final String state;

  /// 顺序不对时示意的后果与提示（不示危险操作、无剂量）。
  final String consequence;
}

class StepFlowSpec {
  const StepFlowSpec(this.steps);

  /// 按排序题的正确顺序排列。
  final List<StepFlowStep> steps;
}

final RegExp _dose = RegExp(r'\d\s*(mL|ml|g|克|毫升)');

/// 解析步骤执行数据；不合法抛 [FormatException]。键为排序题 id。
Map<String, StepFlowSpec> parseStepFlowSpecs(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('步骤执行数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['specs'] is! Map) {
    throw const FormatException('步骤执行数据缺少 specs');
  }
  final out = <String, StepFlowSpec>{};
  for (final e in (root['specs'] as Map).entries) {
    final id = e.key as String;
    final v = e.value;
    if (v is! Map || v['steps'] is! List || (v['steps'] as List).isEmpty) {
      throw FormatException('$id 缺少 steps');
    }
    final actions = <String>{};
    final steps = <StepFlowStep>[];
    for (final s in v['steps'] as List) {
      if (s is! Map) throw FormatException('$id 步骤项须为对象');
      final step = StepFlowStep(
        action: _s(s, 'action', id),
        state: _s(s, 'state', id),
        consequence: _s(s, 'consequence', id),
      );
      if (!actions.add(step.action)) {
        throw FormatException('$id 操作名重复：${step.action}');
      }
      if (_dose.hasMatch(step.state) || _dose.hasMatch(step.consequence)) {
        throw FormatException('$id 文案含剂量');
      }
      steps.add(step);
    }
    out[id] = StepFlowSpec(steps);
  }
  return out;
}

String _s(Map m, String k, String id) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('$id 缺少字段 $k');
  return v;
}

/// 排序题 + 步骤规格 → 实验台题。步数不一致抛 [FormatException]。
/// 仪器架为各步骤文字（顺序按题目 shuffleSeed 打乱），操作为各步的动作名。
LabBenchQuestion sortToLabBench(SortQuestion q, StepFlowSpec spec) {
  if (spec.steps.length != q.expectedOrder.length) {
    throw FormatException('${q.id} 步数不一致');
  }
  final label = {for (final i in q.items) i.id: i.label};
  final steps = <LabStep>[
    for (var i = 0; i < spec.steps.length; i++)
      LabStep(
        apparatus: label[q.expectedOrder[i]]!,
        action: spec.steps[i].action,
        resultState: spec.steps[i].state,
        errorHint: spec.steps[i].consequence,
      ),
  ];
  final apparatus = shuffleListStable(
    q.id,
    steps.map((s) => s.apparatus).toList(),
    salt: q.shuffleSeed,
  );
  final actions = shuffleListStable(
    q.id,
    steps.map((s) => s.action).toList(),
    salt: q.shuffleSeed + 1,
  );
  return LabBenchQuestion(
    id: q.id,
    knowledgePointId: q.knowledgePointId,
    level: q.level,
    title: '实验台：${q.title}',
    safety: q.safety,
    apparatusList: apparatus,
    actions: actions,
    steps: steps,
    groupSize: steps.length,
    explain: q.explain,
  );
}

Future<Map<String, StepFlowSpec>> loadStepFlowSpecs(AssetBundle bundle) async =>
    parseStepFlowSpecs(await bundle.loadString(stepFlowAssetPath));
