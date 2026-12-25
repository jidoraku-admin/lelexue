import '../feedback_entry.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart' as kit;
import 'package:shared/widgets/widgets.dart';

import 'english_settlement.dart';
import 'lx_loading_view.dart';
import '../data/speech_player.dart';
import 'word_icon.dart';
import '../data/unit_repository.dart';
import '../domain/encouragement.dart';
import '../domain/english_game_adapter.dart';
import '../domain/game_kit_bridge.dart';
import '../domain/unit.dart';

/// 翻卡挑战：用本单元的词做英文与中文配对。局数与发牌由 seed 决定，可以再来一局。
class MatchGamePage extends StatefulWidget {
  const MatchGamePage({super.key, required this.assetPath});

  final String assetPath;

  @override
  State<MatchGamePage> createState() => _MatchGamePageState();
}

class _MatchGamePageState extends State<MatchGamePage> {
  final SpeechPlayer _speech = SpeechPlayer();

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );
  kit.MatchEngine? _engine;
  EnglishKitScorer _scorer = EnglishKitScorer();
  Map<String, String> _englishById = {};
  List<int> _mismatch = const [];
  int _moves = 0;
  int _seed = 0;
  Set<String> _missedPairs = {};
  Map<String, String> _zhById = {};

  /// 用共通 game kit 的配对引擎开一局；计分仍由英语层的 [EnglishKitScorer] 负责。
  void _start(Unit unit) {
    final items = wordsToItems(unit.words).take(8).toList();
    _scorer = EnglishKitScorer();
    _englishById = {for (final i in items) i.id: i.text};
    _zhById = {for (final w in unit.words) w.en: w.zh};
    _missedPairs = {};
    _mismatch = const [];
    _moves = 0;
    _engine = kit.MatchEngine(random: Random(_seed))
      ..start(buildMatchConfig(items, _scorer.call));
  }

  void _restart(Unit unit) {
    setState(() {
      _seed++;
      _start(unit);
    });
  }

  bool _isEnglish(kit.MatchCard card) =>
      _englishById[card.pairId] == card.item.prompt;

  void _tap(int index) {
    final engine = _engine!;
    if (_mismatch.isNotEmpty || engine.isMatched(index)) return;
    final first = engine.selectedIndex;
    if (first == index) return;
    final card = engine.cards[index];
    late final bool? result;
    setState(() {
      result = engine.select(index);
      if (first != null) _moves++;
      if (result == false) {
        _mismatch = [first!, index];
        _missedPairs
          ..add(engine.cards[first].pairId)
          ..add(card.pairId);
      }
    });
    if (_isEnglish(card)) _speech.speak(card.item.prompt);
    if (result == false) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() => _mismatch = const []);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('翻卡挑战'),
        actions: [englishReportButton(gameId: 'match_game')],
      ),
      body: FutureBuilder<Unit>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('加载失败：${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const LxLoadingView();
          }
          final unit = snapshot.data!;
          if (_engine == null) _start(unit);
          final engine = _engine!;
          final complete = engine.finished;
          if (complete) {
            return EnglishSettlement(
              key: const ValueKey('match-game-result'),
              firstTryCorrect: _englishById.length - _missedPairs.length,
              total: _englishById.length,
              learned: [
                for (final en in _englishById.values)
                  SettlementLearnedItem(
                    title: en,
                    explanation: '$en = ${_zhById[en] ?? ''}',
                  ),
              ],
              replayLabel: '再来一局',
              onReplay: () => _restart(unit),
              onBack: () => Navigator.of(context).maybePop(),
            );
          }
          final theme = Theme.of(context);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      complete
                          ? '${endingMessage(won: true, points: _scorer.score)}（最高连对 ${_scorer.bestStreak} 次）'
                          : '分数 ${_scorer.score}    已翻 $_moves 次',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    if (!complete && comboText(_scorer.streak) != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          comboText(_scorer.streak)!,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.extent(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  maxCrossAxisExtent: 84,
                  childAspectRatio: 1,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    for (var i = 0; i < engine.cards.length; i++)
                      _CardView(
                        text: engine.cards[i].item.prompt,
                        isEnglish: _isEnglish(engine.cards[i]),
                        matched: engine.isMatched(i),
                        faceUp:
                            engine.selectedIndex == i || _mismatch.contains(i),
                        onTap: () => _tap(i),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: LxButton.secondary(
                  label: complete ? '再来一局' : '重新发牌',
                  onPressed: () => _restart(unit),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CardView extends StatelessWidget {
  const _CardView({
    required this.text,
    required this.isEnglish,
    required this.matched,
    required this.faceUp,
    required this.onTap,
  });

  final String text;
  final bool isEnglish;
  final bool matched;
  final bool faceUp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final showFace = faceUp || matched;

    final BoxDecoration decoration;
    if (matched) {
      decoration = BoxDecoration(
        gradient: LinearGradient(
          colors: [LxColors.correctBg, LxColors.correct],
        ),
      );
    } else if (showFace) {
      decoration = BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isEnglish
              ? [Colors.white, LxColors.correctBg]
              : [Colors.white, LxColors.explainBg],
        ),
      );
    } else {
      decoration = BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.primaryContainer],
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: matched || showFace ? null : onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        scale: matched ? 1.05 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: decoration.copyWith(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: LxColors.tileEdge, width: 2),
            boxShadow: LxColors.cardShadow,
          ),
          padding: const EdgeInsets.all(6),
          child: showFace
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isEnglish)
                        wordPicture(text, size: 22, color: scheme.primary)
                      else
                        const Icon(
                          Icons.translate,
                          size: 20,
                          color: LxColors.brandEdge,
                        ),
                      const SizedBox(height: 4),
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (matched)
                        const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: LxColors.correct,
                        ),
                    ],
                  ),
                )
              : const Center(
                  child: Icon(
                    Icons.star_border,
                    color: LxColors.starOff,
                    size: 28,
                  ),
                ),
        ),
      ),
    );
  }
}
