/// 课本小活动（EN-T-511）：听做、数身体部位、单双数。
/// 这些是课本里的活动，不要求掌握，也不考拼写：只做选择，题目数据全在
/// assets/data/pep/textbook_activities.json，代码里不写死任何一课的内容。
library;

import 'dart:math';

class ActivityOption {
  const ActivityOption({required this.id, required this.label, this.sub = ''});
  final String id;
  final String label;
  final String sub;
}

class ActivityQuestion {
  const ActivityQuestion({
    required this.id,
    required this.kind,
    required this.prompt,
    required this.zh,
    required this.options,
    required this.answer,
    this.raw = const {},
  });

  final String id;

  /// 活动种类：listen_do / count_parts / odd_even 里的 sort、seq。
  final String kind;

  /// 要读出来的英文（可空）。
  final String prompt;
  final String zh;
  final List<ActivityOption> options;
  final String answer;

  /// 原始题目 JSON，页面按种类取画图需要的字段。
  final Map<String, dynamic> raw;
}

/// 取某单元某个活动的题目：[unitKey] 如 unit6，[activity] 为 listen_do / count_parts / odd_even。
/// 单元或活动没有数据返回空表；[count] 为 null 取全部，否则按 [seed] 打乱后取前 count 道。
List<ActivityQuestion> activityQuestionsFromJson(
  Map<String, dynamic> json,
  String unitKey,
  String activity, {
  int seed = 0,
  int? count,
}) {
  final unit = (json['units'] as Map?)?[unitKey] as Map?;
  final act = unit?[activity] as Map?;
  if (act == null) return const [];
  final out = <ActivityQuestion>[];
  for (final t in (act['questions'] as List? ?? const [])) {
    final m = Map<String, dynamic>.from(t as Map);
    final answer = m['answer'] as String?;
    final rawOpts = m['options'] as List?;
    if (answer == null || rawOpts == null || rawOpts.length < 2) continue;
    final options = [
      for (final o in rawOpts)
        if (o is String)
          ActivityOption(id: o, label: o)
        else
          ActivityOption(
            id: (o as Map)['id'] as String,
            label: o['label'] as String? ?? o['id'] as String,
            sub: o['sub'] as String? ?? '',
          ),
    ];
    if (!options.any((o) => o.id == answer)) continue;
    out.add(
      ActivityQuestion(
        id: m['id'] as String? ?? '${activity}_${out.length}',
        kind: m['kind'] as String? ?? activity,
        prompt: m['prompt'] as String? ?? '',
        zh: m['zh'] as String? ?? '',
        options: options,
        answer: answer,
        raw: m,
      ),
    );
  }
  if (activity == 'odd_even') {
    // 单双数：先分类（单双各半），再「找出单数／双数」，最后补齐数列（EN-T-672）。
    final rnd = Random(seed);
    final sort = out.where((q) => q.kind == 'sort').toList()..shuffle(rnd);
    final odds = sort.where((q) => q.answer == 'odd').take(3).toList();
    final evens = sort.where((q) => q.answer == 'even').take(3).toList();
    final mixed = [...odds, ...evens]..shuffle(rnd);
    final pick = out.where((q) => q.kind == 'pick').toList()..shuffle(rnd);
    final pOdd = pick.where((q) => q.raw['parity'] == 'odd').take(1);
    final pEven = pick.where((q) => q.raw['parity'] == 'even').take(1);
    // 再加一道「哪个不是 odd／even」的反问，答案不能靠「同类」一眼扫出来。
    final pNot = pick
        .where((q) => '${q.raw['parity']}'.startsWith('not-'))
        .take(1);
    final picks = [...pOdd, ...pEven, ...pNot]..shuffle(rnd);
    // 补数列：缺口在中间的才有看左右两个数的味道；缺口在两端的最多留一道。
    final seqAll = out.where((q) => q.kind == 'seq').toList()..shuffle(rnd);
    bool inner(ActivityQuestion q) {
      final s = q.raw['seq'] as List;
      final i = s.indexOf(null);
      return i > 0 && i < s.length - 1;
    }

    // 四个选项的最难：同奇偶的选项不止一个，不能只靠「单还是双」蒙对，至少两道。
    bool four(ActivityQuestion q) => q.options.length >= 4;
    // 三道补数列都取缺口在中间的 4 选项题（两端缺口、3 选项连续数的一眼能蒙，不再出）。
    final fourInner = seqAll.where((q) => inner(q) && four(q)).take(3).toList();
    final seq = fourInner.isNotEmpty
        ? fourInner
        : seqAll.where(inner).take(3).toList();
    // 选项洗牌：答案不能总在固定位置（重玩复验：4 选项 7 次第一个就是答案）。
    ActivityQuestion shuffled(ActivityQuestion q) => ActivityQuestion(
      id: q.id,
      kind: q.kind,
      prompt: q.prompt,
      zh: q.zh,
      options: [...q.options]..shuffle(rnd),
      answer: q.answer,
      raw: q.raw,
    );
    final all = [
      for (final q in [...mixed, ...picks, ...seq]) shuffled(q),
    ];
    return count == null ? all : all.take(count).toList();
  }
  out.shuffle(Random(seed));
  return count == null ? out : out.take(count).toList();
}

/// 一局活动的进度：只管顺序与首次答对数；界面不判对错。
class ActivityRound {
  ActivityRound(this.questions) : assert(questions.isNotEmpty);

  final List<ActivityQuestion> questions;
  int index = 0;
  int wrongInItem = 0;
  int firstTry = 0;
  bool answered = false;

  ActivityQuestion get current => questions[index];
  int get total => questions.length;
  bool get isLast => index == questions.length - 1;

  /// 选一个选项；答对返回 true。答对后再点不重复计分。
  bool pick(String optionId) {
    if (answered) return optionId == current.answer;
    if (optionId == current.answer) {
      answered = true;
      if (wrongInItem == 0) firstTry++;
      return true;
    }
    wrongInItem++;
    return false;
  }

  /// 进入下一题；已是最后一题返回 false。
  bool next() {
    if (isLast) return false;
    index++;
    wrongInItem = 0;
    answered = false;
    return true;
  }
}

/// 画图和题目共用的数量表：figure 里每个部位固定画几个。题目答案 = 数量 × 组数，
/// 测试用它校验数据，页面用它画图，所以图和答案不会不一致。
const Map<String, Map<String, int>> activityFigureCounts = {
  'child': {'head': 1, 'eyes': 2, 'toes': 10},
  'spider': {'legs': 8},
  'bee': {'legs': 6, 'wings': 4},
};
