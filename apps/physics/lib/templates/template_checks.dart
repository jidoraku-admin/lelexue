// R10 过关考验（PH-IN-39，依 round2/briefs/r10-checks-in-game.md）。
// 13 个选择关改为各游戏结尾的 2–3 道题；题目取自原题库，不另造题型（0022）。原创。
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/option_shuffle.dart';
import '../core/physics_assets.dart';
import 'template_common.dart';

class CheckSpec {
  const CheckSpec({
    required this.bankId,
    required this.count,
    required this.knowledgeIds,
    this.seed = 0,
  });

  final String bankId;

  /// 抽题种子：同一题库被几个玩法共用时，各玩法用不同种子，考验题就不会完全一样。
  final int seed;
  final int count;

  /// 知识点（题库里的 lesson 键）；空表示整个题库。
  final List<String> knowledgeIds;
}

const checkTextKeys = [
  'title',
  'progress',
  'correct',
  'wrong',
  'next',
  'finish',
  'passed',
  'loadError',
];

class CheckMappingEntry {
  const CheckMappingEntry({
    required this.gameId,
    required this.bankFile,
    required this.spec,
  });

  final String gameId;
  final String bankFile;
  final CheckSpec spec;
}

class CheckMapping {
  const CheckMapping({required this.texts, required this.games});

  final Map<String, String> texts;
  final List<CheckMappingEntry> games;

  /// 被映射（入口应隐藏独立选择关）的题库 id。
  Set<String> get hiddenBankIds => {for (final g in games) g.spec.bankId};

  List<CheckMappingEntry> forGame(String gameId) => [
    for (final g in games)
      if (g.gameId == gameId) g,
  ];
}

CheckMapping parseCheckMapping(Object? root) {
  final texts = parseTexts(root, checkTextKeys, 'check_mapping');
  final raw = root is Map ? root['games'] : null;
  if (raw is! List || raw.isEmpty) {
    throw const FormatException('check_mapping：缺少 games');
  }
  final games = <CheckMappingEntry>[];
  for (final (i, g) in raw.indexed) {
    if (g is! Map) throw FormatException('check_mapping：games[$i] 须为对象');
    String s(String k) {
      final v = g[k];
      if (v is String && v.isNotEmpty) return v;
      throw FormatException('check_mapping：games[$i].$k 缺失');
    }

    final count = g['count'];
    if (count is! int || count < 1) {
      throw FormatException('check_mapping：games[$i].count 须为正整数');
    }
    final kn = g['knowledgeIds'];
    if (kn is! List) {
      throw FormatException('check_mapping：games[$i].knowledgeIds 须为列表');
    }
    games.add(
      CheckMappingEntry(
        gameId: s('gameId'),
        bankFile: s('bankFile'),
        spec: CheckSpec(
          bankId: s('bankId'),
          count: count,
          knowledgeIds: [for (final k in kn) k as String],
        ),
      ),
    );
  }
  return CheckMapping(texts: texts, games: games);
}

String _typeOf(Map<String, dynamic> q) => (q['type'] as String?) ?? 'choice';

/// 按知识点轮流各抽题；种子可复现；同一题型连续 ≤3。
List<Map<String, dynamic>> pickChecks(
  List<Map<String, dynamic>> bank,
  CheckSpec spec, {
  int seed = 0,
}) {
  final rnd = Random(seed);
  final groups = <List<Map<String, dynamic>>>[];
  if (spec.knowledgeIds.isEmpty) {
    groups.add([...bank]..shuffle(rnd));
  } else {
    for (final k in spec.knowledgeIds) {
      final g = [
        for (final q in bank)
          if (q['lesson'] == k) q,
      ]..shuffle(rnd);
      if (g.isNotEmpty) groups.add(g);
    }
  }
  final picked = <Map<String, dynamic>>[];
  var i = 0;
  while (picked.length < spec.count && groups.any((g) => g.isNotEmpty)) {
    final g = groups[i % groups.length];
    i++;
    if (g.isEmpty) continue;
    var q = g.last;
    if (_runWith(picked, q) > 3) {
      // 会连续超过 3 题：改从剩余题里取不同题型的一题；没有就只好取原题。
      for (final h in groups) {
        final j = h.lastIndexWhere((x) => _typeOf(x) != _typeOf(picked.last));
        if (j >= 0) {
          q = h.removeAt(j);
          break;
        }
      }
      if (identical(q, g.last)) g.removeLast();
    } else {
      g.removeLast();
    }
    picked.add(q);
  }
  return picked;
}

/// 把 [q] 接到 [picked] 末尾后，末尾同题型连续的题数。
int _runWith(List<Map<String, dynamic>> picked, Map<String, dynamic> q) {
  var run = 1;
  for (var k = picked.length - 1; k >= 0; k--) {
    if (_typeOf(picked[k]) != _typeOf(q)) break;
    run++;
  }
  return run;
}

/// 过关考验：2–3 题，答错的题最后回放一次，全部走完上报一次 [onPassed]。
class TemplateChecks extends StatefulWidget {
  const TemplateChecks({
    super.key,
    required this.spec,
    required this.onPassed,
    this.onFirstTry,
    this.source,
    this.mappingSource,
    this.bankFile,
    this.seed = 0,
  });

  final CheckSpec spec;
  final VoidCallback onPassed;

  /// 过关时报告每道考验题「第一次作答是否答对」，由所在页面并入结算（星级随首次正确率）。
  final void Function(List<bool> firstTry)? onFirstTry;

  /// 测试注入：题库 JSON。
  final String? source;

  /// 测试注入：check_mapping.json（取文案）。
  final String? mappingSource;

  /// 题库文件名（缺省取映射里 bankId 对应的文件）。
  final String? bankFile;
  final int seed;

  @override
  State<TemplateChecks> createState() => _TemplateChecksState();
}

class _TemplateChecksState extends State<TemplateChecks> {
  CheckMapping? _mapping;
  List<Map<String, dynamic>> _queue = [];
  final List<Map<String, dynamic>> _wrong = [];
  final List<bool> _firstTry = [];
  var _index = 0;
  var _replay = false;
  var _passed = false;
  var _reported = false;
  int? _chosen;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ms =
          widget.mappingSource ??
          await loadPhysicsString(physicsData('check_mapping.json'));
      final mapping = parseCheckMapping(jsonDecode(ms));
      final file =
          widget.bankFile ??
          mapping.games
              .firstWhere((g) => g.spec.bankId == widget.spec.bankId)
              .bankFile;
      final bs = widget.source ?? await loadPhysicsString(physicsData(file));
      final bank = [
        for (final q in (jsonDecode(bs) as Map)['questions'] as List)
          _shuffled(Map<String, dynamic>.from(q as Map)),
      ];
      final picked = pickChecks(bank, widget.spec, seed: widget.seed);
      if (picked.isEmpty) throw const FormatException('题库为空');
      if (!mounted) return;
      setState(() {
        _mapping = mapping;
        _queue = picked;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  String _t(String k, [Map<String, Object> args = const {}]) {
    var t = _mapping!.texts[k]!;
    args.forEach((a, v) => t = t.replaceAll('{$a}', '$v'));
    return t;
  }

  void _choose(int i) {
    if (_chosen != null) return;
    final q = _queue[_index];
    final ok = i == q['answer'];
    setState(() {
      _chosen = i;
      if (!_replay) _firstTry.add(ok);
      if (!ok && !_replay) _wrong.add(q);
    });
  }

  void _next() {
    setState(() {
      _chosen = null;
      _index++;
      if (_index >= _queue.length) {
        if (!_replay && _wrong.isNotEmpty) {
          // 答错的题回放一次，回放后无论结果都算通过，不卡住。
          _replay = true;
          _queue = [..._wrong];
          _index = 0;
        } else {
          _passed = true;
        }
      }
    });
    if (_passed && !_reported) {
      _reported = true;
      widget.onFirstTry?.call(List.of(_firstTry));
      widget.onPassed();
    }
  }

  /// 选项：答完后正确项标绿、选错的标红（红绿之外再加 ✓/✗ 文字，不只靠颜色）。
  Widget _option(int i, String o, Map<String, dynamic> q) {
    final right = _chosen != null && i == q['answer'];
    final bad = _chosen == i && i != q['answer'];
    final btn = LxButton.secondary(
      key: Key('checks-option-$i'),
      label: right ? '✓ $o' : (bad ? '✗ $o' : o),
      onPressed: _chosen == null ? () => _choose(i) : null,
      expand: true,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: (right || bad)
          ? Container(
              key: Key(right ? 'checks-right-$i' : 'checks-bad-$i'),
              decoration: BoxDecoration(
                color: right
                    ? const Color(0xFFD7F2DC)
                    : const Color(0xFFFADADA),
                border: Border.all(
                  color: right
                      ? const Color(0xFF2E9E4F)
                      : const Color(0xFFD64545),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: btn,
            )
          : btn,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Text(_mapping == null ? '$_error' : _t('loadError')),
      );
    }
    if (_mapping == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_passed) {
      return Center(key: const Key('checks-passed'), child: Text(_t('passed')));
    }
    final q = _queue[_index];
    final options = [for (final o in q['options'] as List) o as String];
    final ok = _chosen == q['answer'];
    final last = _index + 1 >= _queue.length && (_replay || _wrong.isEmpty);
    // 嵌在结算页的列表里：不再自带滚动与定高，避免与下方「再来一次」按钮重叠。
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_t('title'), style: Theme.of(context).textTheme.titleMedium),
          Text(_t('progress', {'n': _index + 1, 'total': _queue.length})),
          const SizedBox(height: 12),
          Text(q['prompt'] as String, key: const Key('checks-prompt')),
          const SizedBox(height: 12),
          for (final (i, o) in options.indexed) _option(i, o, q),
          if (_chosen != null) ...[
            Text(ok ? _t('correct') : _t('wrong'), key: const Key('checks-fb')),
            if (!ok) ...[
              const SizedBox(height: 8),
              Text(
                '正确答案：${options[q['answer'] as int]}。'
                '${q['explain'] is String ? q['explain'] : ''}',
                key: const Key('checks-answer'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 8),
            LxButton.primary(
              key: const Key('checks-next'),
              label: last ? _t('finish') : _t('next'),
              onPressed: _next,
              expand: true,
            ),
          ],
        ],
      ),
    );
  }
}

/// 选项排布（PH-IN-62）：按题 id（无则题干）固定种子洗牌并重映射 answer。
Map<String, dynamic> _shuffled(Map<String, dynamic> q) {
  final opts = q['options'];
  final ans = q['answer'];
  if (opts is! List || ans is! int) return q;
  final sh = shuffleOptions('${q['id'] ?? q['prompt']}', [
    for (final o in opts) o as String,
  ], ans);
  return {...q, 'options': sh.options, 'answer': sh.answer};
}

/// 结算前先做考验：有考验时先只显示考验题，答完才进结算（星级随首次正确率，含考验题）；
/// 没有考验就直接结算。避免「考验还没答，结算与星级已经出来」。
class ChecksThenSettle extends StatefulWidget {
  const ChecksThenSettle({
    super.key,
    required this.settle,
    this.spec,
    this.onPassed,
    this.source,
    this.mappingSource,
  });

  final CheckSpec? spec;
  final VoidCallback? onPassed;
  final String? source;
  final String? mappingSource;

  /// 考验答完（或没有考验）后显示的结算；参数为考验题的首次作答结果，要并入结算成绩。
  final Widget Function(List<bool> checkResults) settle;

  @override
  State<ChecksThenSettle> createState() => _ChecksThenSettleState();
}

class _ChecksThenSettleState extends State<ChecksThenSettle> {
  late bool _done = widget.spec == null;
  List<bool> _results = const [];

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.settle(_results);
    return TemplateChecks(
      spec: widget.spec!,
      source: widget.source,
      mappingSource: widget.mappingSource,
      onFirstTry: (r) => _results = r,
      seed: widget.spec!.seed,
      onPassed: () {
        widget.onPassed?.call();
        if (mounted) setState(() => _done = true);
      },
    );
  }
}
