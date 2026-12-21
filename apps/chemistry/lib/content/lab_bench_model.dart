import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;

import 'chemistry_edition.dart';

/// C-R2 实验台的数据与状态机（纯 Dart）。新课只填 JSON：仪器、步骤、台面状态都在数据里。
String get labBenchAssetPath =>
    chemistryAssetPath('data/chemistry_lab_bench.json');

class LabStep {
  const LabStep({
    required this.apparatus,
    required this.action,
    required this.resultState,
    required this.errorHint,
  });
  final String apparatus;
  final String action;

  /// 做对后台面的状态描述（示意文字，不示危险画面）。
  final String resultState;

  /// 做错时「应该怎样」的方向提示，不直接给出答案。
  final String errorHint;
}

class LabBenchQuestion {
  const LabBenchQuestion({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.safety,
    required this.apparatusList,
    required this.actions,
    required this.steps,
    required this.groupSize,
    required this.explain,
  });
  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final String safety;
  final List<String> apparatusList;

  /// 台面「操作」按钮（步骤里出现过的操作加干扰操作）。
  final List<String> actions;
  final List<LabStep> steps;
  final int groupSize;
  final String explain;
}

class StepOutcome {
  const StepOutcome({
    required this.ok,
    required this.state,
    required this.hint,
  });
  final bool ok;

  /// 当前台面状态（做错时保持不变）。
  final String state;

  /// 做错时的提示；做对为空。
  final String hint;
}

class LabBenchMachine {
  LabBenchMachine(this.question)
    : _steps = question.steps.take(question.groupSize).toList();

  final LabBenchQuestion question;
  final List<LabStep> _steps;
  int _index = 0;

  int get current => _index;
  int get total => _steps.length;
  bool get finished => _index >= _steps.length;
  bool get canUndo => _index > 0;
  String get state => _index == 0 ? '' : _steps[_index - 1].resultState;

  /// 取仪器并做操作。仪器不在清单里属非法输入，抛 [ArgumentError]。
  StepOutcome tryStep(String apparatus, String action) {
    if (!question.apparatusList.contains(apparatus)) {
      throw ArgumentError('非法仪器：$apparatus');
    }
    if (finished) return StepOutcome(ok: false, state: state, hint: '');
    final s = _steps[_index];
    if (s.apparatus == apparatus && s.action == action) {
      _index++;
      return StepOutcome(ok: true, state: s.resultState, hint: '');
    }
    return StepOutcome(ok: false, state: state, hint: s.errorHint);
  }

  /// 撤销上一步（回到上一步完成前的状态）。
  void undo() {
    if (_index > 0) _index--;
  }
}

List<LabBenchQuestion> parseLabBenchQuestions(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('实验台数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['questions'] is! List) {
    throw const FormatException('实验台数据缺少 questions');
  }
  final ids = <String>{};
  final out = <LabBenchQuestion>[];
  for (final r in root['questions'] as List) {
    if (r is! Map) throw const FormatException('题目项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('题目 id 重复：$id');
    final list = r['apparatusList'];
    if (list is! List || list.isEmpty || list.any((e) => e is! String)) {
      throw FormatException('$id 缺少 apparatusList');
    }
    final apparatus = list.cast<String>();
    final sl = r['steps'];
    if (sl is! List || sl.isEmpty) throw FormatException('$id steps 不能为空');
    final steps = <LabStep>[];
    for (final s in sl) {
      if (s is! Map) throw FormatException('$id 步骤项须为对象');
      final a = _str(s, 'apparatus');
      if (!apparatus.contains(a)) {
        throw FormatException('$id 步骤仪器不在 apparatusList：$a');
      }
      steps.add(
        LabStep(
          apparatus: a,
          action: _str(s, 'action'),
          resultState: _str(s, 'resultState'),
          errorHint: _str(s, 'errorHint'),
        ),
      );
    }
    final extra = r['extraActions'];
    final actions = <String>{
      for (final s in steps) s.action,
      if (extra is List) ...extra.whereType<String>(),
    }.toList();
    final gs = (r['groupSize'] as num?)?.toInt() ?? steps.length;
    if (gs < 1 || gs > steps.length) {
      throw FormatException('$id groupSize 不合法：$gs');
    }
    out.add(
      LabBenchQuestion(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        level: (r['level'] as num?)?.toInt() ?? 1,
        title: _str(r, 'title'),
        safety: (r['safety'] as String?) ?? '',
        apparatusList: apparatus,
        actions: actions,
        steps: steps,
        groupSize: gs,
        explain: _str(r, 'explain'),
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('实验台数据为空');
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

Future<List<LabBenchQuestion>> loadLabBenchQuestions(
  AssetBundle bundle,
) async => parseLabBenchQuestions(await bundle.loadString(labBenchAssetPath));
