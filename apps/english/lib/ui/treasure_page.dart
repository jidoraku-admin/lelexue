import '../feedback_entry.dart';
import '../data/english_assets.dart';

import 'package:material_ui/material_ui.dart';

import 'lx_loading_view.dart';

import '../data/speech_player.dart';
import '../domain/judge_listen_choose.dart' show JudgeVerdict;
import '../domain/listen_choose_question.dart';
import '../domain/treasure_round.dart';
import 'listen_choose_card.dart';

/// 寻宝配对页面（WBS 8.6，英语-29）：把 TreasureRound 接到听选题库与 ListenChooseCard。
/// 每处宝藏听一段音频，选出对应的选项；选错可再选，次数用完则宝藏错过。
class TreasurePage extends StatefulWidget {
  const TreasurePage({super.key, required this.assetPath, this.bankSource});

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

class _TreasurePageState extends State<TreasurePage> {
  final SpeechPlayer _speech = SpeechPlayer();
  TreasureRound? _round;
  bool _loaded = false;
  JudgeVerdict? _verdict;
  int _cardSeed = 0;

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
      _round = TreasureRound(bank);
      _loaded = true;
    });
  }

  void _choose(int index) {
    final v = _round!.submit(index);
    if (v == JudgeVerdict.invalid) return;
    setState(() {
      _verdict = v;
      _cardSeed++; // 换新卡片，选项重新可选。
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('寻宝配对'),
        actions: [englishReportButton(gameId: 'treasure')],
      ),
      body: !_loaded
          ? const LxLoadingView()
          : r!.questions.isEmpty
          ? const Center(key: Key('treasure-empty'), child: Text('这个单元暂时没有宝藏'))
          : r.finished
          ? _result(r)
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
        // 挖宝格：点一格去挖，挖到的亮宝石，错过的打叉。
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < r.states.length; i++)
              InkWell(
                key: Key('treasure-spot-$i'),
                onTap: r.states[i] == TreasureState.hidden
                    ? () => setState(() {
                        if (r.selectSpot(i)) {
                          _verdict = null;
                          _cardSeed++;
                        }
                      })
                    : null,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: i == r.currentIndex
                        ? const Color(0xFFFFE082)
                        : const Color(0xFFD7CCC8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    r.states[i] == TreasureState.found
                        ? Icons.diamond
                        : r.states[i] == TreasureState.missed
                        ? Icons.cancel_outlined
                        : Icons.grid_view,
                  ),
                ),
              ),
          ],
        ),
        if (q.prompt.isNotEmpty) Text(q.prompt),
        if (_verdict == JudgeVerdict.wrong)
          Text('没找到，再试一次：${q.explanation}', key: const Key('treasure-retry')),
        ListenChooseCard(
          key: ValueKey('${q.id}-$_cardSeed'),
          player: r.player,
          options: q.options,
          onPlay: (_) => _speech.speak(q.audio),
          onChoose: _choose,
        ),
      ],
    );
  }

  Widget _result(TreasureRound r) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(r.succeeded ? Icons.diamond : Icons.explore_off, size: 64),
        Text(
          r.succeeded
              ? '寻宝成功！找到 ${r.foundCount} / ${r.questions.length} 处'
              : '宝藏没找够：找到 ${r.foundCount} / ${r.questions.length}，需要 ${r.treasuresNeeded}',
          key: const Key('treasure-result'),
        ),
      ],
    ),
  );
}
