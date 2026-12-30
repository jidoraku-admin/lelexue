import 'dart:convert';

import 'en_content_width.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';
import 'package:shared/widgets/widgets.dart' show LxButton;

import '../data/english_assets.dart';
import '../domain/gate_round.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../feedback_entry.dart';
import '../data/speech_player.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 机关门页面（WBS 8.3，英语-26；EN-T-616 重做）：
/// 门上画着一个词，门牌写着句型（带空格），从三把钥匙（整句）里选出词和句型都对的那把。
/// 选错锁会抖一下、钥匙作废；每扇门试两次；通过数达标机关门打开。
class GatePage extends StatefulWidget {
  const GatePage({
    super.key,
    required this.assetPath,
    this.doorsSource,
    this.seed,
  });

  final String assetPath;

  /// 测试可直接传入机关门数据原文；为空时按 assetPath 同目录的 gate_doors.json 读取。
  final String? doorsSource;

  /// 钥匙洗牌的种子；为空时用当前时间，每次进门顺序不同。
  final int? seed;

  /// unit1.json → pep/gate_doors.json。
  static String dataPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    return '${dir}gate_doors.json';
  }

  static String unitKeyFor(String unitAssetPath) => unitAssetPath
      .substring(unitAssetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<GatePage> createState() => _GatePageState();
}

class _GatePageState extends State<GatePage>
    with SingleTickerProviderStateMixin {
  GateRound? _round;
  List<GateDoor> _bank = const [];
  bool _loaded = false;
  JudgeVerdict? _verdict;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  final SpeechPlayer _speech = SpeechPlayer();
  late final int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    var doors = <GateDoor>[];
    try {
      final src =
          widget.doorsSource ??
          await englishBundle.loadString(
            GatePage.dataPathFor(widget.assetPath),
          );
      doors = gateDoorsFromJson(
        jsonDecode(src) as Map<String, dynamic>,
        GatePage.unitKeyFor(widget.assetPath),
      );
    } catch (_) {
      // 该单元没有机关门数据：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _bank = doors;
      _round = GateRound(doors, seed: _seed, guards: 4, shuffleBank: true);
      _loaded = true;
    });
  }

  void _pick(String key) {
    final r = _round!;
    final v = r.pick(key);
    if (v == JudgeVerdict.invalid) return;
    // 选错的钥匙可能是故意放的错句（如 It's a elephant.），不配音，免得孩子听多了记成错的说法；选对后才读正确的句子。
    if (v != JudgeVerdict.wrong) _speech.speak(key);
    if (v == JudgeVerdict.wrong) _shake.forward(from: 0);
    setState(() {
      _verdict = v;
      _lastWrong = v == JudgeVerdict.wrong ? key : null;
    });
  }

  String? _lastWrong;

  /// 按选错的那把钥匙给提示：词不对就让看图；句型不对就指出钥匙里哪里和门牌对不上
  /// （词形、顺序或多少了词），不直接给答案（EN-T-664）。
  String _retryHint(GateDoor d) {
    final i = _lastWrong == null ? -1 : d.keys.indexOf(_lastWrong!);
    if (i == 1) {
      return '锁没打开，这把钥匙作废了。钥匙里的词和门上的图对不上，再看看门上画的是什么。';
    }
    return '锁没打开，这把钥匙作废了。${gateGrammarHint(d.answer, i < 0 ? d.keys.last : d.keys[i])}';
  }

  void _next() => setState(() {
    _round!.next();
    _verdict = null;
  });

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('机关门'),
        actions: [englishReportButton(gameId: 'gate')],
      ),
      body: EnContentWidth(
        child: !_loaded
            ? const LxLoadingView()
            : r!.doors.isEmpty
            ? const Center(key: Key('gate-empty'), child: Text('这个单元暂时没有机关门'))
            : r.finished
            ? _result(r)
            : _door(r),
      ),
    );
  }

  Widget _door(GateRound r) {
    final d = r.currentDoor!;
    final done = r.doorDone;
    final opened = r.states[r.currentIndex] == GateGuardState.passed;
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '守卫 ${r.currentIndex + 1} / ${r.total}',
            key: const Key('gate-progress'),
          ),
          Row(
            children: [
              for (final s in r.states)
                Icon(
                  s == GateGuardState.passed
                      ? Icons.check_circle
                      : s == GateGuardState.blocked
                      ? Icons.cancel
                      : Icons.shield,
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('门上有两条线索：门上的图，和门牌上的句型。选出能把这扇门打开的钥匙。'),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _shake,
            builder: (_, child) => Transform.translate(
              offset: Offset(
                (1 - _shake.value) * 14 * (_shake.value * 12 % 2 < 1 ? 1 : -1),
                0,
              ),
              child: child,
            ),
            child: Container(
              key: const Key('gate-door'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: opened
                    ? const Color(0xFFC8E6C9)
                    : const Color(0xFF8D6E63),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(80),
                  bottom: Radius.circular(8),
                ),
                border: Border.all(color: const Color(0xFF5D4037), width: 4),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: d.badge.isNotEmpty
                        ? SizedBox(
                            width: 96,
                            height: 96,
                            child: Center(
                              child: Text(
                                d.badge,
                                key: const Key('gate-badge'),
                                style: Theme.of(context)
                                    .textTheme
                                    .displayMedium,
                              ),
                            ),
                          )
                        : wordArtPicture(d.word, size: 96),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    key: const Key('gate-pattern'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      d.pattern,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Icon(
                    opened ? Icons.lock_open : Icons.lock,
                    key: Key(opened ? 'gate-unlocked' : 'gate-lock'),
                    color: Colors.white,
                    size: 32,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_verdict == JudgeVerdict.wrong && !done)
            Text(_retryHint(d), key: const Key('gate-retry')),
          if (done)
            Text(
              opened ? '咔嗒！门开了。${d.explain}' : '这扇门没打开。正确钥匙是：${d.answer}',
              key: const Key('gate-message'),
            ),
          const SizedBox(height: 8),
          for (final k in r.keys)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                key: Key('gate-key-$k'),
                icon: const Icon(Icons.vpn_key),
                style: OutlinedButton.styleFrom(
                  backgroundColor: r.spentKeys.contains(k)
                      ? scheme.surfaceContainerHighest
                      : null,
                ),
                onPressed: done || r.spentKeys.contains(k)
                    ? null
                    : () => _pick(k),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    k,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
            ),
          if (done)
            LxButton.primary(
              key: const Key('gate-next'),
              label: r.currentIndex + 1 >= r.total ? '看结果' : '下一扇门',
              onPressed: _next,
            ),
        ],
      ),
    );
  }

  /// 统一结算页：乐乐、星级随一次开门的数量、学到内容点开看句型讲解。
  Widget _result(GateRound r) => EnglishSettlement(
    key: const Key('gate-result'),
    firstTryCorrect: r.firstTryCount,
    total: r.total,
    learned: [
      for (final d in r.doors)
        SettlementLearnedItem(
          title: d.answer,
          explanation: d.explain.isEmpty ? d.answer : d.explain,
        ),
    ],
    onReplay: () => setState(() {
      // 每局从 6 扇门里随机抽 4 扇，再来一组换一批（EN-T-656）。
      _round = GateRound(
        _bank,
        seed: DateTime.now().millisecondsSinceEpoch,
        guards: 4,
        shuffleBank: true,
        avoidIds: [for (final d in r.doors) d.id],
      );
      _verdict = null;
    }),
    onBack: () => Navigator.of(context).maybePop(),
  );
}

/// 钥匙 [wrong] 和正确句子 [right] 比较，说出语法上哪一处不对（不说出正确写法）。
String gateGrammarHint(String right, String wrong) {
  // 先把缩写拆开再比较：I'm = I am，It's = It is，这样 I'm five years old. 和
  // I am five year old. 才能对到真正错的词 year（EN-T-690）。
  const contractions = {
    "i'm": ['i', 'am'],
    "it's": ['it', 'is'],
    "that's": ['that', 'is'],
    "what's": ['what', 'is'],
    "he's": ['he', 'is'],
    "she's": ['she', 'is'],
    "don't": ['do', 'not'],
  };
  List<String> toks(String x) {
    final out = <String>[];
    for (final t in x.split(RegExp(r'\s+'))) {
      if (t.isEmpty) continue;
      final b = t.replaceAll(RegExp(r'[.,?!]'), '').toLowerCase();
      out.addAll(contractions[b] ?? [b]);
    }
    return out;
  }

  final a = toks(right), b = toks(wrong);
  if (a.length == b.length) {
    final sameSet = ([...a]..sort()).join(' ') == ([...b]..sort()).join(' ');
    if (sameSet) return '钥匙里的词都对，但顺序不对，读一读门牌句型，句子该怎么排？';
    for (var k = 0; k < a.length; k++) {
      if (a[k] != b[k]) {
        return '钥匙里的「${b[k]}」用得不对，和门牌句型对一对，这个词该换成什么形式？';
      }
    }
  }
  // 句子长短不同：指出第一处对不上的词。
  for (var k = 0; k < b.length; k++) {
    if (k >= a.length || a[k] != b[k]) {
      return '钥匙里「${b[k]}」这里和门牌句型对不上，是不是多了或少了一个词？';
    }
  }
  return '钥匙里的句子和门牌句型不一样，再对对门牌上的句型。';
}
