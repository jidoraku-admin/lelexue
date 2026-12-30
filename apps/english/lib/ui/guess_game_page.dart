import 'dart:convert';
import 'dart:math';

import 'en_content_width.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/unit_repository.dart';
import '../domain/picture_guess_round.dart';
import '../domain/unit.dart';
import '../feedback_entry.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 20 个问题（EN-T-618 重做）：系统藏了一张图片卡，
/// 玩家问「是/否」问题（最多 4 个）排除卡片，再点图猜；有「提示」按钮告诉你问哪个更有用。
class GuessGamePage extends StatefulWidget {
  const GuessGamePage({
    super.key,
    required this.assetPath,
    this.fixedSecretIndex,
  });

  final String assetPath;

  /// 仅供测试：固定答案下标，让 golden 图每次一致；正式玩法留空即每局随机。
  final int? fixedSecretIndex;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}guess_clues.json';

  @override
  State<GuessGamePage> createState() => _GuessGamePageState();
}

class _GuessGamePageState extends State<GuessGamePage> {
  late final Future<(Unit, Map<String, dynamic>)> _future = _load();
  PictureGuessRound? _round;
  final List<String> _log = [];
  String _note = '';

  Future<(Unit, Map<String, dynamic>)> _load() async {
    final unit = await const UnitRepository().load(widget.assetPath);
    final json = jsonDecode(
      await englishBundle.loadString(
        GuessGamePage.dataPathFor(widget.assetPath),
      ),
    ) as Map<String, dynamic>;
    return (unit, json);
  }

  String get _unitKey => widget.assetPath
      .substring(widget.assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  PictureGuessRound? _newRound(Map<String, dynamic> json) {
    final c = guessCluesFromJson(json, _unitKey);
    if (c.cards.length < 3 || c.questions.isEmpty) return null;
    return PictureGuessRound(
      cards: c.cards,
      questions: c.questions,
      seed: Random().nextInt(1 << 30),
      secretIndex: widget.fixedSecretIndex,
    );
  }

  void _restart(Map<String, dynamic> json) => setState(() {
    _round = _newRound(json);
    _log.clear();
    _note = '';
  });

  void _ask(int i) {
    final r = _round!;
    final yes = r.ask(i);
    if (yes == null) return;
    setState(() {
      _log.insert(0, '问：${r.questions[i].text}　答：${yes ? '是' : '否'}');
      _note = yes ? '是！不符合的卡片变灰了。' : '不是。符合的卡片变灰了。';
    });
  }

  void _hint() {
    final r = _round!;
    final i = r.hint();
    setState(() {
      _note = i == null
          ? '问题差不多问完了，可以直接点图猜。'
          : '提示：试试问「${r.questions[i].text}」，能一下排除很多卡片。';
    });
  }

  void _guess(String w) {
    final r = _round!;
    final ok = r.guess(w);
    setState(() {
      _log.insert(0, '猜：$w　${ok ? '猜对了！' : '不对，这张卡片排除了。'}');
      _note = ok ? '' : '不对，这张排除了，再想想。';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('20 个问题'),
        actions: [englishReportButton(gameId: 'guess_game')],
      ),
      body: EnContentWidth(
        child: FutureBuilder<(Unit, Map<String, dynamic>)>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('加载失败：${snapshot.error}'));
            }
            if (!snapshot.hasData) return const LxLoadingView();
            final (unit, json) = snapshot.data!;
            final r = _round ??= _newRound(json);
            if (r == null) {
              return const Center(
                key: Key('guess-empty'),
                child: Text('这个单元暂时没有 20 个问题'),
              );
            }
            if (r.over) return _result(r, unit, json);
            return _play(r);
          },
        ),
      ),
    );
  }

  Widget _result(PictureGuessRound r, Unit unit, Map<String, dynamic> json) {
    final zh = <String, String>{
      for (final w in unit.words) w.en.toLowerCase(): w.zh,
    };
    final z = zh[r.secret.toLowerCase()];
    return EnglishSettlement(
      key: const ValueKey('guess-game-result'),
      firstTryCorrect: r.won && r.wrong == 0 ? 1 : 0,
      total: 1,
      learned: [
        SettlementLearnedItem(
          title: r.secret,
          explanation: z == null ? r.secret : '${r.secret}：$z',
        ),
      ],
      onReplay: () => _restart(json),
      onBack: () => Navigator.of(context).maybePop(),
    );
  }

  Widget _play(PictureGuessRound r) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LxCard(
            padding: const EdgeInsets.all(12),
            child: Text(
              '系统藏了一张图片卡。选一个「是/否」问题问问看，不符合的卡片会变灰；最多问 ${r.maxQuestions} 个问题，然后点图猜。猜错 ${r.maxWrong} 次这一局就结束。',
              key: const Key('guess-intro'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '已问 ${r.asked}/${r.maxQuestions}　还剩 ${r.alive.length} 张可能的卡片',
            key: const Key('guess-progress'),
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in r.cards) _card(w, r.isAlive(w), () => _guess(w)),
            ],
          ),
          if (_note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _note,
              key: const Key('guess-note'),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  r.canAsk ? '选一个问题问：' : '问题问完了，点图猜一猜：',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              LxButton.secondary(
                key: const Key('guess-hint'),
                label: '提示',
                expand: false,
                onPressed: _hint,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (r.canAsk)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < r.questions.length; i++)
                  if (!r.wasAsked(i))
                    LxButton.secondary(
                      key: Key('guess-q-$i'),
                      label: r.questions[i].text,
                      expand: false,
                      onPressed: () => _ask(i),
                    ),
              ],
            ),
          const SizedBox(height: 12),
          for (final line in _log) Text(line),
        ],
      ),
    );
  }

  Widget _card(String word, bool alive, VoidCallback onTap) => Opacity(
    opacity: alive ? 1 : 0.25,
    child: InkWell(
      key: Key('guess-card-$word'),
      onTap: alive ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 84,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFBDBDBD)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            wordArtPicture(word, size: 60),
            const SizedBox(height: 4),
            Text(word, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ),
  );
}
