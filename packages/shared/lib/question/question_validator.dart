/// 题目校验器（question-model.md 第 6 节 V1–V15）。
/// 只检查结构与流程，不判断内容正确性。返回全部错误，不在第一条处停止。
library question_validator;

/// 一条校验错误。
class QuestionIssue {
  const QuestionIssue(this.rule, this.path, this.message);

  /// 规则编号，如 `V3`。
  final String rule;

  /// 出错字段路径，如 `answer.index`。
  final String path;
  final String message;

  @override
  String toString() => '$rule $path: $message';

  @override
  bool operator ==(Object other) =>
      other is QuestionIssue &&
      other.rule == rule &&
      other.path == path &&
      other.message == message;

  @override
  int get hashCode => Object.hash(rule, path, message);
}

/// 学科题型注册表：`itemType` → 对应的 `answer.kind`。
typedef ItemTypeRegistry = Map<String, String>;

const _subjects = <String>{'english', 'math', 'chinese', 'physics', 'chemistry'};
const _stages = <String>{'primary', 'junior', 'senior'};
const _statuses = <String>{'draft', 'pending_review', 'published', 'retired'};
const _kinds = <String>{'choice', 'multi', 'text', 'pairs', 'sequence'};
const _stageGrades = <String, List<int>>{
  'primary': [1, 6],
  'junior': [7, 9],
  'senior': [10, 12],
};
// 决定 0029 第 4 条：{subject}.g{grade}.v{1|2}.u{NN}.k{NNN}；旧式 g{grade}{a|b} 兼容。
final _kpPattern =
    RegExp(r'^([a-z]+)\.g(\d{1,2})(?:[ab]|\.v[12])\.u(\d{2})\.k(\d{3})$');

/// 校验单道题（V1–V11、V14）。
///
/// - [registry]：该学科已注册题型（V6、V9）；为 null 时跳过这两条。
/// - [assetIds]：学科资源清单中的资源 ID（V11，仅发布状态检查）；为 null 时跳过。
List<QuestionIssue> validateQuestion(
  Map<String, dynamic> q, {
  ItemTypeRegistry? registry,
  Set<String>? assetIds,
}) {
  final out = <QuestionIssue>[];
  void add(String rule, String path, String msg) =>
      out.add(QuestionIssue(rule, path, msg));

  final status = q['status'];
  final published = status == 'published';

  // V1 必填字段
  const required = [
    'id', 'subject', 'stage', 'grade', 'volume', 'unit', 'knowledgePoints',
    'itemType', 'difficulty', 'stem', 'answer', 'source', 'version', 'status',
  ];
  for (final k in required) {
    if (q[k] == null) add('V1', k, '必填字段缺失');
  }
  if (published) {
    for (final k in const ['explanation', 'review']) {
      if (q[k] == null) add('V1', k, '发布时必填');
    }
  }

  // V2 枚举
  if (q['subject'] != null && !_subjects.contains(q['subject'])) {
    add('V2', 'subject', '取值不在枚举内：${q['subject']}');
  }
  if (q['stage'] != null && !_stages.contains(q['stage'])) {
    add('V2', 'stage', '取值不在枚举内：${q['stage']}');
  }
  if (status != null && !_statuses.contains(status)) {
    add('V2', 'status', '取值不在枚举内：$status');
  }
  final answer = q['answer'];
  final kind = answer is Map ? answer['kind'] : null;
  if (answer != null && !_kinds.contains(kind)) {
    add('V2', 'answer.kind', '取值不在枚举内：$kind');
  }
  final source = q['source'];
  if (source is Map &&
      (source['origin'] is! String || (source['origin'] as String).isEmpty)) {
    add('V2', 'source.origin', '来源类别缺失或为空');
  }

  // V3 数值范围
  final grade = q['grade'];
  if (grade != null && (grade is! int || grade < 1 || grade > 12)) {
    add('V3', 'grade', '应为 1–12 的整数');
  }
  final volume = q['volume'];
  if (volume != null && volume != 1 && volume != 2) {
    add('V3', 'volume', '应为 1 或 2');
  }
  final diff = q['difficulty'];
  if (diff != null && (diff is! int || diff < 1 || diff > 5)) {
    add('V3', 'difficulty', '应为 1–5 的整数');
  }

  // V4 学段与年级相容
  final range = _stageGrades[q['stage']];
  if (range != null && grade is int && (grade < range[0] || grade > range[1])) {
    add('V4', 'stage', '学段 ${q['stage']} 与年级 $grade 不相容');
  }

  // V5 知识点编码
  final kps = q['knowledgePoints'];
  if (kps != null) {
    if (kps is! List || kps.isEmpty) {
      add('V5', 'knowledgePoints', '至少 1 项');
    } else {
      for (var i = 0; i < kps.length; i++) {
        final m =
            kps[i] is String ? _kpPattern.firstMatch(kps[i] as String) : null;
        if (m == null) {
          add('V5', 'knowledgePoints[$i]',
              '格式应为 {subject}.g{grade}.v{1|2}.u{NN}.k{NNN}');
        } else if (m.group(1) != q['subject']) {
          add('V5', 'knowledgePoints[$i]', '学科前缀与 subject 不一致');
        }
      }
    }
  }

  // V6、V9 题型注册
  final itemType = q['itemType'];
  if (registry != null && itemType is String) {
    final expect = registry[itemType];
    if (expect == null) {
      add('V6', 'itemType', '题型未登记：$itemType');
    } else if (kind != null && kind != expect) {
      add('V9', 'answer.kind', '题型 $itemType 登记为 $expect，实际为 $kind');
    }
  }

  // V7 题干
  final stem = q['stem'];
  if (stem != null && !_contentOk(stem)) add('V7', 'stem', '题干至少含一项内容');

  // V8 选项与答案索引
  final options = q['options'];
  final isChoice = kind == 'choice' || kind == 'multi';
  if (isChoice && options == null) add('V8', 'options', '选择类题型必填');
  if (options != null) {
    if (options is! List || options.length < 2 || options.length > 6) {
      add('V8', 'options', '长度应为 2–6');
    } else {
      final texts = <String>{};
      for (var i = 0; i < options.length; i++) {
        if (!_contentOk(options[i])) add('V7', 'options[$i]', '选项至少含一项内容');
        final t = options[i] is Map ? options[i]['text'] : null;
        if (isChoice && t is String && !texts.add(t)) {
          add('V8', 'options[$i]', '选项文本重复');
        }
      }
      if (answer is Map) {
        final List idx = kind == 'choice'
            ? [answer['index']]
            : (kind == 'multi' && answer['indexes'] is List
                ? answer['indexes'] as List
                : const []);
        for (final x in idx) {
          if (x is! int || x < 0 || x >= options.length) {
            add('V8', 'answer', '答案索引 $x 超出选项范围');
          }
        }
        if (kind == 'sequence' && answer['order'] is List) {
          final ids = options.map((o) => o is Map ? o['id'] : null).toList();
          final order = answer['order'] as List;
          if (order.length != ids.length ||
              order.toSet().length != order.length ||
              !order.every(ids.contains)) {
            add('V8', 'answer.order', '应与 options 的 id 一一对应');
          }
        }
      }
    }
  }
  if (answer is Map) {
    if (kind == 'multi') {
      final ix = answer['indexes'];
      if (ix is! List || ix.isEmpty || ix.toSet().length != ix.length) {
        add('V8', 'answer.indexes', '应非空且去重');
      }
    }
    if (kind == 'pairs') {
      final ps = answer['pairs'];
      var ok = ps is List && ps.isNotEmpty;
      if (ok) {
        final l = <Object?>{}, r = <Object?>{};
        for (final p in ps) {
          if (p is! List || p.length != 2) {
            ok = false;
            break;
          }
          if (!l.add(p[0]) || !r.add(p[1])) ok = false;
        }
      }
      if (!ok) add('V8', 'answer.pairs', '应为左右各不重复的 [left, right] 列表');
    }
    // V10 text 答案
    if (kind == 'text') {
      final acc = answer['accepted'];
      if (acc is! List ||
          acc.isEmpty ||
          acc.any((e) => e is! String || e.isEmpty)) {
        add('V10', 'answer.accepted', '应非空且无空串');
      }
    }
  }

  // params 只检查是 JSON 对象
  if (q['params'] != null && q['params'] is! Map) {
    add('V2', 'params', '应为对象');
  }

  // V11 资源存在（发布前）
  if (published && assetIds != null) {
    void check(Object? c, String path) {
      if (c is! Map) return;
      for (final f in const ['audio', 'image']) {
        final v = c[f];
        if (v is String && !assetIds.contains(v)) {
          add('V11', '$path.$f', '资源 ID 不在资源清单中：$v');
        }
      }
    }

    check(stem, 'stem');
    check(q['explanation'], 'explanation');
    if (options is List) {
      for (var i = 0; i < options.length; i++) {
        check(options[i], 'options[$i]');
      }
    }
  }

  // V14 发布审核
  if (published) {
    final review = q['review'];
    if (review is Map) {
      if (review['result'] != 'pass') {
        add('V14', 'review.result', '发布需 result = pass');
      }
      final who = review['reviewer'];
      if (who is! String || who.trim().isEmpty) {
        add('V14', 'review.reviewer', '审核人标识缺失');
      }
    }
  }

  return out;
}

bool _contentOk(Object? c) =>
    c is Map &&
    ['text', 'audio', 'image']
        .any((k) => c[k] is String && (c[k] as String).isNotEmpty);

/// V12：导入时检查 `(subject, id, version)` 不重复。
List<QuestionIssue> validateUniqueness(List<Map<String, dynamic>> questions) {
  final out = <QuestionIssue>[];
  final seen = <String>{};
  for (var i = 0; i < questions.length; i++) {
    final q = questions[i];
    final key = '${q['subject']}|${q['id']}|${q['version']}';
    if (!seen.add(key)) {
      out.add(QuestionIssue('V12', '[$i]', '(subject, id, version) 重复：$key'));
    }
  }
  return out;
}

const _transitions = <String, Set<String>>{
  'draft': {'pending_review'},
  'pending_review': {'published', 'draft'},
  'published': {'retired', 'pending_review'},
  'retired': <String>{},
};

/// V13、V15：校验从 [before] 到 [after] 的状态变更与版本规则。
/// [before] 为 null 表示新建，不检查。
List<QuestionIssue> validateTransition(
  Map<String, dynamic>? before,
  Map<String, dynamic> after,
) {
  final out = <QuestionIssue>[];
  if (before == null) return out;
  final from = before['status'], to = after['status'];
  if (from != to && !(_transitions[from]?.contains(to) ?? false)) {
    out.add(QuestionIssue('V13', 'status', '不允许的状态转换：$from → $to'));
  }
  if (from == 'published' && to == 'pending_review') {
    final bv = before['version'], av = after['version'];
    if (bv is! int || av is! int || av != bv + 1) {
      out.add(const QuestionIssue('V15', 'version', '修改已发布题目须 version + 1'));
    }
  }
  if (from == 'published' && to == 'published') {
    final changed = before.keys
        .toSet()
        .union(after.keys.toSet())
        .any((k) => k != 'version' && '${before[k]}' != '${after[k]}');
    if (changed && after['version'] == before['version']) {
      out.add(const QuestionIssue('V15', 'version', '已发布题目内容变化但 version 未递增'));
    }
  }
  return out;
}
