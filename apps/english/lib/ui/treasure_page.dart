import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import '../data/speech_player.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/listen_choose_question.dart';
import '../domain/treasure_round.dart';
import 'listen_choose_card.dart';
import 'word_icon.dart';
import '../domain/word_art_index.dart' show wordArtAssetFor;
import 'english_settlement.dart';

import 'package:shared/widgets/settlement_panel.dart';
import 'package:shared/widgets/widgets.dart' show AudioCaption;

import '../data/caption_store.dart';

/// 寻宝配对页面（WBS 8.6，英语-29）：把 TreasureRound 接到听选题库与 ListenChooseCard。
/// 每处宝藏听一段音频，选出对应的选项；选错可再选，次数用完则宝藏错过。
class TreasurePage extends StatefulWidget {
  const TreasurePage({
    super.key,
    required this.assetPath,
    this.bankSource,
    this.seed,
  });

  /// 洗题用的种子；不给就按当前时间，保证每次进来出的宝藏不一样。
  final int? seed;

  final String assetPath;

  /// 测试可直接传入题库原文；为空时按 assetPath 读取。
  final String? bankSource;

  /// unit1.json → question_bank/unit1_listen_choose.json。
  static String bankPathFor(String unitAssetPath) {
    final slash = unitAssetPath.lastIndexOf('/');
    final dir = slash < 0 ? '' : unitAssetPath.substring(0, slash + 1);
    final name = unitAssetPath.substring(slash + 1).replaceAll('.json', '');
    return '${dir}question_bank/${name}_listen_choose.json';
  }

  @override
  State<TreasurePage> createState() => _TreasurePageState();
}

class _TreasurePageState extends State<TreasurePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  ({String title, String word})? _found;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  final SpeechPlayer _speech = SpeechPlayer();
  TreasureRound? _round;
  bool _loaded = false;
  JudgeVerdict? _verdict;
  int _cardSeed = 0;
  late int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

  /// 一局 9 处宝藏（题库不足 9 题就有几题挖几处），每局洗牌。
  TreasureRound _newRound(List<ListenChooseQuestion> bank) =>
      TreasureRound(bank, spots: 9, seed: _seed++);
  List<ListenChooseQuestion> _bank = const [];
  int _firstTry = 0;
  final Set<int> _wrongSpots = {};
  bool _skippedNote = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var bank = <ListenChooseQuestion>[];
    try {
      final src =
          widget.bankSource ??
          await englishBundle.loadString(
            TreasurePage.bankPathFor(widget.assetPath),
          );
      bank = parseListenChooseBank(src);
    } catch (_) {
      // 该单元没有听选题库：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _bank = bank;
      _round = _newRound(bank);
      _loaded = true;
    });
  }

  void _choose(int index) {
    final spot = _round!.currentIndex;
    final q0 = _round!.currentQuestion!;
    final v = _round!.submit(index);
    if (v == JudgeVerdict.invalid) return;
    if (v == JudgeVerdict.correct) {
      if (!_wrongSpots.contains(spot)) _firstTry++;
    } else {
      _wrongSpots.add(spot);
    }
    // 错满次数后这一格算「没挖到」，已换到下一格：别把上一格的「再试一次」留给下一格。
    final skipped =
        v == JudgeVerdict.wrong &&
        (_round!.currentIndex != spot || _round!.finished);
    if (v == JudgeVerdict.wrong) _shake.forward(from: 0);
    setState(() {
      _found = v == JudgeVerdict.correct
          ? (title: q0.options[q0.answerIndex], word: q0.audio)
          : null;
      _verdict = skipped ? null : v;
      _skippedNote = skipped;
      _cardSeed++; // 换新卡片，选项重新可选。
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    if (_loaded && r!.questions.isNotEmpty && r.finished) {
      return EnglishSettlement(
        key: const Key('treasure-result'),
        firstTryCorrect: _firstTry,
        total: r.questions.length,
        learned: [
          for (final q in r.questions)
            SettlementLearnedItem(
              title: q.options[q.answerIndex],
              explanation: q.explanation.isEmpty
                  ? '听到的是：${q.options[q.answerIndex]}'
                  : q.explanation,
            ),
        ],
        onReplay: () => setState(() {
          _round = _newRound(_bank);
          _firstTry = 0;
          _wrongSpots.clear();
          _skippedNote = false;
          _found = null;
          _verdict = null;
          _cardSeed++;
        }),
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('寻宝配对'),
        actions: [englishReportButton(gameId: 'treasure')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.questions.isEmpty
          ? const Center(key: Key('treasure-empty'), child: Text('这个单元暂时没有宝藏'))
          : _spot(r),
    );
  }

  Widget _spot(TreasureRound r) {
    final q = r.currentQuestion!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '点一格挖宝：第 ${r.currentIndex + 1} 格（共 ${r.questions.length} 格）',
          key: const Key('treasure-progress'),
        ),
        // 挖宝格分成片区，每片 3 格：点一格去挖，泥土盖着的格子挖到后亮出宝石，错过的打叉。
        for (var z = 0; z * 3 < r.states.length; z++) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              '片区 ${z + 1}：已挖到 ${r.states.skip(z * 3).take(3).where((e) => e == TreasureState.found).length}/${r.states.skip(z * 3).take(3).length}',
              key: Key('treasure-zone-$z'),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = z * 3; i < r.states.length && i < z * 3 + 3; i++)
                InkWell(
                  key: Key('treasure-spot-$i'),
                  onTap: r.states[i] == TreasureState.hidden
                      ? () => setState(() {
                          if (r.selectSpot(i)) {
                            _verdict = null;
                            _skippedNote = false;
                            _found = null;
                            _cardSeed++;
                          }
                        })
                      : null,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: r.states[i] == TreasureState.found
                          ? const Color(0xFFB3E5FC)
                          : i == r.currentIndex
                          ? const Color(0xFFFFE082)
                          : const Color(0xFFA1887F),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      r.states[i] == TreasureState.found
                          ? Icons.diamond
                          : r.states[i] == TreasureState.missed
                          ? Icons.cancel_outlined
                          : Icons.terrain,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (_found != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              key: const Key('treasure-found'),
              children: [
                if (wordArtAssetFor(_found!.word) != null)
                  wordArtPicture(_found!.word, size: 48),
                const SizedBox(width: 8),
                Expanded(child: Text('挖到了！宝物是「${_found!.title}」。')),
              ],
            ),
          ),
        if (q.prompt.isNotEmpty) Text(q.prompt),
        if (_skippedNote)
          const Text('上一格没挖到，这一格重新听，再试试。', key: Key('treasure-skipped')),
        if (_verdict == JudgeVerdict.wrong)
          // 答错时不念出讲解：讲解里直接写着答案（如「elephant 是大象」），会让孩子不用听就能选对。
          const Text('没找到，再听一遍，再试一次。', key: Key('treasure-retry')),
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(
              (1 - _shake.value) * 12 * (_shake.value * 12 % 2 < 1 ? 1 : -1),
              0,
            ),
            child: child,
          ),
          child: ListenChooseCard(
            key: ValueKey('${q.id}-$_cardSeed'),
            player: r.player,
            options: q.options,
            onPlay: (_) {
              _speech.speak(q.audio);
              setState(() {});
            },
            onChoose: _choose,
          ),
        ),
        if (q.audio.isNotEmpty)
          AudioCaption(
            key: const Key('treasure-caption'),
            text: q.audio,
            playedCount: r.player.played,
            settings: englishCaptions,
            resetKey: '${q.id}-$_cardSeed',
          ),
      ],
    );
  }
}
