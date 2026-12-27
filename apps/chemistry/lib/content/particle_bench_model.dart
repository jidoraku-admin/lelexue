import 'dart:convert';

import 'chemistry_edition.dart';

/// C-R8 粒子/配平台的数据与判定（纯 Dart）。新课只填 JSON：粒子、规则、方程式都在数据里。
String get particleBenchAssetPath =>
    chemistryAssetPath('data/chemistry_particle_tasks.json');

/// 台面上各粒子的数量（粒子 id → 个数）。
typedef BenchState = Map<String, int>;

class ParticleKind {
  const ParticleKind({
    required this.id,
    required this.label,
    this.atoms = const {},
  });
  final String id;
  final String label;

  /// 该粒子含的原子数（元素符号 → 个数），配平类规则使用。
  final Map<String, int> atoms;
}

/// 规则类型：count_equals / balanced / ratio。
class ParticleRule {
  const ParticleRule({
    required this.type,
    required this.args,
    required this.hint,
  });
  final String type;
  final Map<String, Object?> args;

  /// 未满足时的提示（只提示方向，不泄露答案）。
  final String hint;
}

class ParticleTask {
  const ParticleTask({
    required this.id,
    required this.knowledgePointId,
    required this.title,
    required this.particles,
    required this.rules,
    required this.groupSize,
    required this.safety,
    required this.explain,
    this.mode = '',
  });
  final String id;
  final String knowledgePointId;
  final String title;
  final List<ParticleKind> particles;
  final List<ParticleRule> rules;
  final int groupSize;
  final String safety;
  final String explain;

  /// 玩法模式：空为加减粒子的计数台；'electrolysis' 为水通电的拆分、重组、收集玩法。
  final String mode;
}

class ParticleResult {
  const ParticleResult({required this.failedRules});
  final List<ParticleRule> failedRules;
  bool get ok => failedRules.isEmpty;
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

int _int(Object? v, String what) {
  if (v is! int) throw FormatException('$what 须为整数');
  return v;
}

List<String> _ids(Object? v, String what) {
  if (v is! List || v.isEmpty || v.any((e) => e is! String)) {
    throw FormatException('$what 须为非空字符串列表');
  }
  return v.cast<String>();
}

bool _check(ParticleTask t, ParticleRule r, BenchState s) {
  int n(String id) => s[id] ?? 0;
  switch (r.type) {
    case 'count_equals':
      return n(r.args['particle']! as String) == r.args['count'];
    case 'ratio':
      final a = r.args['a']! as String;
      final b = r.args['b']! as String;
      final ra = r.args['ra']! as int;
      final rb = r.args['rb']! as int;
      return n(a) > 0 && n(b) > 0 && n(a) * rb == n(b) * ra;
    case 'balanced':
      final left = _ids(r.args['left'], 'left');
      final right = _ids(r.args['right'], 'right');
      final byId = {for (final p in t.particles) p.id: p};
      final all = [...left, ...right];
      if (all.any((id) => n(id) <= 0)) return false;
      if (all.map(n).reduce(_gcd) != 1) return false; // 系数须为最简整数比
      Map<String, int> total(List<String> side) {
        final m = <String, int>{};
        for (final id in side) {
          byId[id]!.atoms.forEach((e, c) => m[e] = (m[e] ?? 0) + c * n(id));
        }
        return m;
      }

      final l = total(left);
      final rr = total(right);
      return l.length == rr.length &&
          l.entries.every((e) => rr[e.key] == e.value);
    default:
      throw FormatException('未知规则类型：${r.type}');
  }
}

/// 判定：所有规则同时满足才算完成。
ParticleResult judgeParticle(ParticleTask t, BenchState s) => ParticleResult(
  failedRules: [
    for (final r in t.rules)
      if (!_check(t, r, s)) r,
  ],
);

String _str(Map r, String k) {
  final v = r[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

List<ParticleTask> parseParticleTasks(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('粒子台数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['tasks'] is! List) {
    throw const FormatException('粒子台数据缺少 tasks');
  }
  final ids = <String>{};
  final out = <ParticleTask>[];
  for (final r in root['tasks'] as List) {
    if (r is! Map) throw const FormatException('任务项须为对象');
    final id = _str(r, 'id');
    if (!ids.add(id)) throw FormatException('任务 id 重复：$id');
    final pl = r['particles'];
    if (pl is! List || pl.isEmpty) throw FormatException('$id 缺少 particles');
    final particles = <ParticleKind>[];
    final pids = <String>{};
    for (final p in pl) {
      if (p is! Map) throw FormatException('$id 粒子项须为对象');
      final pid = _str(p, 'id');
      if (!pids.add(pid)) throw FormatException('$id 粒子 id 重复：$pid');
      final atoms = <String, int>{};
      final a = p['atoms'];
      if (a is Map) {
        a.forEach((k, v) => atoms['$k'] = _int(v, '$id.$pid.atoms'));
      }
      particles.add(
        ParticleKind(id: pid, label: _str(p, 'label'), atoms: atoms),
      );
    }
    final rl = r['rules'];
    if (rl is! List || rl.isEmpty) throw FormatException('$id 缺少 rules');
    final rules = <ParticleRule>[];
    for (final x in rl) {
      if (x is! Map) throw FormatException('$id 规则项须为对象');
      final type = _str(x, 'type');
      final args = Map<String, Object?>.from(x['args'] as Map? ?? {});
      void known(String k) {
        final v = args[k];
        if (v is! String || !pids.contains(v)) {
          throw FormatException('$id 规则 $type 的 $k 不是已有粒子：$v');
        }
      }

      switch (type) {
        case 'count_equals':
          known('particle');
          _int(args['count'], '$id count');
        case 'ratio':
          known('a');
          known('b');
          if (_int(args['ra'], '$id ra') <= 0 ||
              _int(args['rb'], '$id rb') <= 0) {
            throw FormatException('$id ratio 比值须为正');
          }
        case 'balanced':
          for (final pid in [
            ..._ids(args['left'], '$id left'),
            ..._ids(args['right'], '$id right'),
          ]) {
            if (!pids.contains(pid)) {
              throw FormatException('$id 规则引用了未知粒子：$pid');
            }
          }
        default:
          throw FormatException('$id 未知规则类型：$type');
      }
      rules.add(ParticleRule(type: type, args: args, hint: _str(x, 'hint')));
    }
    out.add(
      ParticleTask(
        id: id,
        knowledgePointId: _str(r, 'knowledgePointId'),
        title: _str(r, 'title'),
        particles: particles,
        rules: rules,
        groupSize: (r['groupSize'] as int?) ?? 1,
        safety: (r['safety'] as String?) ?? '',
        explain: _str(r, 'explain'),
        mode: (r['mode'] as String?) ?? '',
      ),
    );
  }
  if (out.isEmpty) throw const FormatException('粒子台数据为空');
  return out;
}
