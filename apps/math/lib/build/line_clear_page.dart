// MA-104 下落方块消行画面：点一块、再点要放的行；满行即消。
// 不自动下落、不加速、不计时；放不下只标「多了几份」，不扣分、不失败。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../layout/math_layout.dart';
import '../mastery/mastery_tracker.dart';
import 'learned_knowledge.dart';
import 'math_settlement.dart';
import 'math_verdict.dart';
import 'line_clear_judge.dart';
import '../catalog/kp_id.dart';

class LineClearItem {
  const LineClearItem({
    required this.id,
    required this.prompt,
    required this.capacities,
    required this.pieces,
    required this.knowledgePointId,
    this.pre = const [],
  });
  final String id;
  final String prompt;
  final List<int> capacities;
  final List<int> pieces;
  final String knowledgePointId;

  /// 每行开局已摆好的份数（「差几格」的花样关）；空表示都是空行。
  final List<int> pre;

  int preAt(int r) => r < pre.length ? pre[r] : 0;
}

/// 解析消行题目；块的份数必须恰好能凑满所有行（出题自检），否则抛 [FormatException]。
List<LineClearItem> parseLineClearItems(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
    throw const FormatException('根节点须含 items 数组');
  }
  final seen = <String>{};
  final items = <LineClearItem>[];
  for (final e in decoded['items'] as List) {
    if (e is! Map<String, dynamic>) {
      throw const FormatException('每个 item 必须是对象');
    }
    final id = e['id'];
    final kp = e['knowledgePoint'];
    final prompt = e['prompt'];
    if (id is! String || kp is! String || prompt is! String) {
      throw const FormatException('id、knowledgePoint、prompt 必须是字符串');
    }
    if (e['itemType'] != 'math.build' || e['variant'] != 'line_clear') {
      throw FormatException('$id：itemType 须为 math.build，variant 须为 line_clear');
    }
    if (!seen.add(id)) throw FormatException('$id：id 重复');
    if (!isValidKnowledgePointId(kp)) {
      throw FormatException('$id：knowledgePoint 格式不合法');
    }
    List<int> ints(String k) {
      final v = e[k];
      if (v is! List || v.isEmpty || v.any((x) => x is! int || x <= 0)) {
        throw FormatException('$id：$k 须是正整数数组');
      }
      return v.cast<int>();
    }

    final caps = ints('rows');
    final pieces = ints('pieces');
    final preRaw = e['pre'];
    final pre = <int>[];
    if (preRaw != null) {
      if (preRaw is! List ||
          preRaw.length != caps.length ||
          preRaw.any((x) => x is! int || x < 0)) {
        throw FormatException('$id：pre 须是与 rows 等长的非负整数数组');
      }
      pre.addAll(preRaw.cast<int>());
    }
    final left = [
      for (var i = 0; i < caps.length; i++)
        caps[i] - (i < pre.length ? pre[i] : 0),
    ];
    if (left.any((x) => x <= 0)) {
      throw FormatException('$id：pre 不能把一行摆满');
    }
    if (!LineClearBoard.solvable(left, pieces)) {
      throw FormatException('$id：块凑不满各行');
    }
    items.add(
      LineClearItem(
        id: id,
        prompt: prompt,
        capacities: caps,
        pieces: pieces,
        knowledgePointId: kp,
        pre: pre,
      ),
    );
  }
  return items;
}

class _Snap {
  _Snap(this.rows, this.hand, this.placed);
  final List<(int, List<int>)> rows;
  final List<int> hand;
  final List<List<int>> placed;
}

class LineClearPage extends StatefulWidget {
  const LineClearPage({
    super.key,
    required this.item,
    this.onDone,
    this.onMiss,
    this.onBackToLearn,
  });
  final LineClearItem item;

  /// 放不下时「回去看讲解」的入口（MA-303）。
  final VoidCallback? onBackToLearn;
  final VoidCallback? onDone;

  /// 放不下时回调，只用于记录，不扣分。
  final VoidCallback? onMiss;

  @override
  State<LineClearPage> createState() => _LineClearPageState();
}

/// 消行特效开关（淡出与音效），默认开；只存本机。
class LineClearEffects {
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);
  static const _k = 'lx_math_line_clear_effects';

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      enabled.value = p.getBool(_k) ?? true;
    } catch (_) {}
  }

  static Future<void> set(bool v) async {
    enabled.value = v;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_k, v);
    } catch (_) {}
  }
}

class _LineClearPageState extends State<LineClearPage> {
  late LineClearBoard _board = _newBoard();
  late List<int> _hand = List.of(widget.item.pieces);
  int? _selected; // 手上第几块
  late List<List<int>> _placed = _newPlaced(); // 每行已放的块，消行时拼出「为什么能消」

  LineClearBoard _newBoard() => LineClearBoard(
    rows: [
      for (var i = 0; i < widget.item.capacities.length; i++)
        ClearRow(
          capacity: widget.item.capacities[i],
          filled: widget.item.preAt(i) > 0 ? [widget.item.preAt(i)] : const [],
        ),
    ],
  );
  List<List<int>> _newPlaced() => [
    for (var i = 0; i < widget.item.capacities.length; i++)
      widget.item.preAt(i) > 0 ? <int>[widget.item.preAt(i)] : <int>[],
  ];

  static const _stuckMsg = '剩下的块凑不满行了。点「撤一步」或「重摆这关」再试，不扣星。';

  // 每放一块前存一份快照，「撤一步」回到上一份；撤销和重摆都不扣星、不算答错。
  final List<_Snap> _history = [];

  void _save() => _history.add(
    _Snap(
      [for (final r in _board.rows) (r.capacity, List.of(r.filled))],
      List.of(_hand),
      [for (final p in _placed) List.of(p)],
    ),
  );

  void _undo() {
    if (_history.isEmpty) return;
    final h = _history.removeLast();
    setState(() {
      _board = LineClearBoard(
        rows: [for (final (c, f) in h.rows) ClearRow(capacity: c, filled: f)],
      );
      _hand = h.hand;
      _placed = h.placed;
      _cleared = _board.rows.length < widget.item.capacities.length
          ? widget.item.capacities.length - _board.rows.length
          : 0;
      _combo = 0;
      _gap = 9;
      _selected = null;
      _ghosts.clear();
      _msg = '撤回一步了。';
      _wrongNow = false;
    });
  }

  /// 重摆这关：棋盘和手上的块回到本关开头；不扣分、不算答错。
  void _reset() => setState(() {
    _history.clear();
    _board = _newBoard();
    _hand = List.of(widget.item.pieces);
    _placed = _newPlaced();
    _selected = null;
    _cleared = 0;
    _combo = 0;
    _gap = 9;
    _ghosts.clear();
    _msg = '重摆好了，先点一块，再点要放的那一行。';
    _wrongNow = false;
  });

  /// 剩下的块已经凑不满剩下的行（摆进死局）。
  bool get _stuck =>
      !_board.isDone &&
      !LineClearBoard.solvable([for (final r in _board.rows) r.left], _hand);
  String _msg = '先点一块，再点要放的那一行。';
  bool _wrongNow = false; // 刚放不下：显示 ✗、做法提示和回讲解
  int _cleared = 0; // 本关已消掉的行数
  int _combo = 0; // 连消：两次消行之间最多隔一步放块
  int _gap = 9; // 距上一次消行放了几块
  // 刚消掉的行：淡出约 0.4 秒并带小星星，结束后移除（减少动画时不显示）。
  final List<(int, int)> _ghosts = []; // (编号, 消掉那行的格数)
  int _ghostSeq = 0;

  @override
  void initState() {
    super.initState();
    LineClearEffects.load(); // 读回本机保存的特效开关
  }

  void _tapRow(int r) {
    final s = _selected;
    if (s == null) {
      setState(() {
        _msg = '先点手上的一块。';
        _wrongNow = false;
      });
      return;
    }
    final size = _hand[s];
    final cap = _board.rows[r].capacity;
    _wrongNow = false;
    _save();
    final res = _board.place(r, size);
    if (res.outcome == PlaceOutcome.overflow ||
        res.outcome == PlaceOutcome.invalid) {
      _history.removeLast(); // 没放成，不留快照
    }
    setState(() {
      switch (res.outcome) {
        case PlaceOutcome.overflow:
          _msg = '这一行放不下，多了 ${res.over} 份，换一行试试。';
          _wrongNow = true;
          widget.onMiss?.call();
        case PlaceOutcome.placed:
          _hand.removeAt(s);
          _selected = null;
          _placed[r].add(size);
          _gap++;
          if (_gap > 1) _combo = 0;
          _msg = '放好了。';
          if (_stuck) _msg = _stuckMsg;
        case PlaceOutcome.cleared:
          _hand.removeAt(s);
          _selected = null;
          _cleared++;
          _combo = _gap <= 1 && _combo > 0 ? _combo + 1 : 1;
          _gap = 0;
          final parts = [..._placed[r], size]..sort();
          _msg = '凑满啦！${parts.join('+')}=$cap，这一行消掉！';
          if (_combo >= 2 && !_board.isDone) {
            _msg = '$_msg 连消 $_combo 行，真棒！';
          }
          _placed.removeAt(r); // 棋盘消行后行下标整体前移
          if (_stuck) _msg = _stuckMsg;
          if (LineClearEffects.enabled.value) {
            if (!(MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
              _ghosts.add((_ghostSeq++, cap));
            }
            // 音效走共通对错反馈；静音或无后端时静默，画面淡出与文字就是替代。
            FeedbackSound.instance?.play(FeedbackTone.correct);
          }
        case PlaceOutcome.invalid:
          break;
      }
    });
    if (_board.isDone) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.item.prompt, key: const Key('lc-prompt')),
        ValueListenableBuilder<bool>(
          valueListenable: LineClearEffects.enabled,
          builder: (context, on, _) => SwitchListTile(
            key: const Key('lc-effects-switch'),
            dense: true,
            title: const Text('消行特效与音效'),
            value: on,
            onChanged: LineClearEffects.set,
          ),
        ),
        for (final (gid, cap) in List.of(_ghosts))
          TweenAnimationBuilder<double>(
            key: ValueKey('ghost-$gid'),
            tween: Tween(begin: 1, end: 0),
            duration: const Duration(milliseconds: 400),
            onEnd: () {
              if (mounted && _ghosts.isNotEmpty) {
                setState(() => _ghosts.removeWhere((g) => g.$1 == gid));
              }
            },
            builder: (context, v, _) => Opacity(
              opacity: v,
              // MA-302：格子多、屏幕窄（360 宽）时整体缩小，不再横向溢出。
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  key: const Key('lc-ghost'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < cap; i++)
                      Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.all(1),
                        color: const Color(0xFF81C784),
                      ),
                    const Icon(
                      Icons.auto_awesome,
                      size: 20,
                      color: Color(0xFF2E7D32),
                    ),
                  ],
                ),
              ),
            ),
          ),
        for (var r = 0; r < _board.rows.length; r++)
          Semantics(
            button: true,
            container: true,
            excludeSemantics: true,
            label:
                '第 ${r + 1} 行，已放 ${_board.rows[r].used} 格，一共 ${_board.rows[r].capacity} 格，点一下把选中的块放进这一行',
            onTap: () => _tapRow(r),
            child: GestureDetector(
              key: Key('lc-row-$r'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _tapRow(r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _board.rows[r].capacity; i++)
                      Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.all(1),
                        color: i < _board.rows[r].used
                            ? const Color(0xFF81C784)
                            : const Color(0xFFE3F2FD),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (_board.isDone)
          const Text('全部消完啦！', key: Key('lc-done'))
        else
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < _hand.length; i++)
                GestureDetector(
                  key: Key('lc-piece-$i'),
                  onTap: () => setState(() => _selected = i),
                  child: Container(
                    width: _hand[i] * 28.0,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4DB6AC),
                      border: Border.all(
                        width: 3,
                        color: _selected == i
                            ? const Color(0xFFFFB300)
                            : const Color(0x00000000),
                      ),
                    ),
                    child: Text('${_hand[i]}'),
                  ),
                ),
            ],
          ),
        if (_cleared > 0)
          Text(
            _combo >= 2 ? '已消 $_cleared 行 · 连消 ×$_combo' : '已消 $_cleared 行',
            key: const Key('lc-combo'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        if (_wrongNow) ...[
          MathEnsureVisible(
            child: MathVerdict(
              ok: false,
              child: Text(_msg, key: const Key('lc-msg')),
            ),
          ),
          MathWrongHelp(
            hint: '一行要正好凑满才能消：先看这一行还空几份，再选大小合适的块。',
            hintKey: const Key('lc-hint'),
            onBackToLearn: widget.onBackToLearn,
            backKey: const Key('lc-learn'),
          ),
        ] else
          Text(_msg, key: const Key('lc-msg')),
        if (!_board.isDone)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                key: const Key('lc-undo'),
                onPressed: _history.isEmpty ? null : _undo,
                child: const Text('撤一步'),
              ),
              TextButton(
                key: const Key('lc-reset'),
                onPressed: _reset,
                child: const Text('重摆这关'),
              ),
            ],
          ),
      ],
    );
  }
}

/// 一组消行关卡依次做；每关没放不下过就记对，否则记错。无计时、不设失败。
class LineClearSeriesPage extends StatefulWidget {
  const LineClearSeriesPage({
    super.key,
    required this.items,
    this.tracker,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final List<LineClearItem> items;
  final MasteryTracker? tracker;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  State<LineClearSeriesPage> createState() => _LineClearSeriesPageState();
}

class _LineClearSeriesPageState extends State<LineClearSeriesPage> {
  late final MasteryTracker _tracker = widget.tracker ?? MasteryTracker();
  int _index = 0;
  bool _missed = false;
  bool _solved = false;
  int _roundCorrect = 0;
  int _roundTotal = 0;

  @override
  Widget build(BuildContext context) {
    if (_index >= widget.items.length) {
      return mathSettlement(
        prefix: 'lc',
        tracker: _tracker,
        learned: knowledgeItems([
          for (final it in widget.items) it.prompt,
        ], lineClearKnowledge),
        firstTryCorrect: _roundCorrect,
        total: _roundTotal,
        // 换不了题的玩法不放「再玩一组」，与其他玩法统一（MA-185 ⑦）。
      );
    }
    final item = widget.items[_index];
    // MA-112：「下一关」固定在底部（占位不变），出现时页面不位移。
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            '第 ${_index + 1} / ${widget.items.length} 题',
            key: const Key('lc-progress'),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: LineClearPage(
              key: ValueKey(item.id),
              item: item,
              onBackToLearn: widget.onBackToLearn,
              onMiss: () => _missed = true,
              onDone: () {
                if (_solved) return;
                _solved = true;
                _roundTotal++;
                if (!_missed) _roundCorrect++;
                _tracker.record(item.knowledgePointId, !_missed);
                final drafts = _tracker.takeNewDrafts();
                if (drafts.isNotEmpty) widget.onMasteryDrafts?.call(drafts);
                setState(() {});
              },
            ),
          ),
        ),
        SizedBox(
          height: 64,
          child: _solved
              ? Center(
                  child: ElevatedButton(
                    key: const Key('lc-next'),
                    onPressed: () => setState(() {
                      _index++;
                      _missed = false;
                      _solved = false;
                    }),
                    child: Text(
                      _index + 1 >= widget.items.length ? '完成' : '下一题',
                    ),
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

/// 读题目文件后进入消行关卡；读不出时给友好提示。
class LineClearPracticeLoader extends StatelessWidget {
  const LineClearPracticeLoader({
    super.key,
    required this.loadSource,
    this.onMasteryDrafts,
    this.onBackToLearn,
  });
  final Future<String> Function() loadSource;
  final void Function(List<MasteryDraft> drafts)? onMasteryDrafts;
  final VoidCallback? onBackToLearn;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: loadSource(),
      builder: (context, snap) {
        if (snap.hasError) {
          return mathLoadFrame(
            context,
            const Center(
              key: Key('lc-load-error'),
              child: Text('这组题暂时打不开，先去做别的题吧。'),
            ),
          );
        }
        if (!snap.hasData) {
          return mathLoadFrame(
            context,
            const Center(child: CircularProgressIndicator()),
          );
        }
        // MA-108：外层练习外壳已有标题栏，这里不再套第二层。
        return LineClearSeriesPage(
          items: parseLineClearItems(snap.data!),
          onMasteryDrafts: onMasteryDrafts,
          onBackToLearn: onBackToLearn,
        );
      },
    );
  }
}
