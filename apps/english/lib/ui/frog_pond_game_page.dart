import '../feedback_entry.dart';

import 'dart:async';
import 'dart:math';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'lx_loading_view.dart';
import '../data/speech_player.dart';
import '../data/unit_repository.dart';
import '../domain/encouragement.dart';
import '../domain/english_game_adapter.dart';
import '../domain/game_item.dart';
import '../domain/kit_falling_round.dart';
import '../domain/unit.dart';

/// 青蛙吃虫（荷塘版，EN-T-226）：单词虫子静止停在荷叶上，看中文提示点中对的那一只。
///
/// 替代原下落版（S-45-z 真人测试反馈：单词从上往下移动，眼睛要一直追着看，很累）。
/// 练的知识点与题量不变：仍是本单元单词的中译英辨认，一局 10 个目标词、3 条命，
/// 规则仍由 [KitFallingRound]（共通 FallingChoiceEngine）裁判；画面不移动、不限时。
class FrogPondGamePage extends StatefulWidget {
  const FrogPondGamePage({super.key, required this.assetPath, this.seed});

  final String assetPath;

  /// 随机种子。不传时每局随机；测试传固定值，使荷叶上的单词可复现。
  final int? seed;

  @override
  State<FrogPondGamePage> createState() => _FrogPondGamePageState();
}

class _FrogPondGamePageState extends State<FrogPondGamePage> {
  late final Future<Unit> _future = const UnitRepository().load(
    widget.assetPath,
  );
  final SpeechPlayer _speech = SpeechPlayer();
  late final Random _random = Random(widget.seed);
  late int _seed = widget.seed ?? 0;
  KitFallingRound? _round;
  List<GameItem> _all = const [];
  List<GameItem> _pads = const [];
  final Set<String> _wrong = {};
  Timer? _toastTimer;
  String? _toast;
  int _praiseCount = 0;

  static const int _goal = 10;

  /// 每个目标词同时出现的荷叶数（目标 1 只 + 干扰 5 只）。
  static const int _padCount = 6;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _speech.dispose();
    super.dispose();
  }

  void _start(Unit unit) {
    _all = wordsToItems(unit.words);
    _round = KitFallingRound(
      items: _all,
      goal: _goal,
      scoreForStreak: pointsForStreak,
      seed: _seed++,
    );
    _toast = null;
    _layout();
    setState(() {});
  }

  /// 为当前目标词摆一池荷叶：目标 + 随机干扰词，位置打乱后固定不动。
  void _layout() {
    final round = _round;
    _wrong.clear();
    if (round == null || round.isOver) return;
    final others = _all.where((w) => w.id != round.target.id).toList()
      ..shuffle(_random);
    _pads = [round.target, ...others.take(_padCount - 1)]..shuffle(_random);
  }

  void _tap(GameItem word) {
    final round = _round;
    if (round == null || round.isOver || _wrong.contains(word.id)) return;
    late bool ok;
    setState(() {
      ok = round.hit(word);
      if (ok) {
        _showToast(
          '${praiseFor(_praiseCount++)}  ${comboText(round.streak) ?? ''}'
              .trim(),
        );
        _layout();
      } else {
        _wrong.add(word.id);
        _showToast('不是这个哦，扣一条命');
      }
    });
    if (ok) _speech.speak(word.text);
  }

  void _showToast(String text) {
    _toast = text;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('青蛙吃虫'),
        actions: [englishReportButton(gameId: 'frog_pond_game')],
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
          final round = _round;
          if (round == null) {
            return _IntroPanel(onStart: () => _start(unit));
          }
          return _pond(context, unit, round);
        },
      ),
    );
  }

  Widget _pond(BuildContext context, Unit unit, KitFallingRound round) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: LxColors.correctBg,
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                round.isOver ? '' : '找：${round.target.label}',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '分数 ${round.points}   进度 ${round.score}/${round.goal}   ${List.filled(round.lives.clamp(0, 3), '❤').join()}',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(
                height: 40,
                child: Center(
                  child: Text(
                    _toast ?? '',
                    key: const ValueKey('pond-toast'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: LxColors.brandEdge,
                    ),
                  ),
                ),
              ),
              if (!round.isOver)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final w in _pads)
                      _LilyPad(
                        key: ValueKey('pad-${w.id}'),
                        text: w.text,
                        wrong: _wrong.contains(w.id),
                        onTap: () => _tap(w),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              Center(
                child: SvgPicture.asset(
                  'assets/art/frog.svg',
                  width: 84,
                  height: 84,
                ),
              ),
            ],
          ),
          if (round.isOver)
            Center(
              child: LxCard(
                padding: const EdgeInsets.all(24),
                child: Padding(
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        round.isWon ? '太棒了！' : '再试一次',
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        endingMessage(won: round.isWon, points: round.points),
                        textAlign: TextAlign.center,
                      ),
                      if (round.bestStreak >= 2)
                        Text('最高连击 ${round.bestStreak} 次'),
                      const SizedBox(height: 12),
                      LxButton.primary(
                        label: '再玩一局',
                        onPressed: () => _start(unit),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 开始前的玩法说明。
class _IntroPanel extends StatelessWidget {
  const _IntroPanel({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('怎么玩', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              '上面写着中文，荷叶上停着几只单词虫子，点中对应的英文单词。'
              '虫子不会动，慢慢看；点对得分，连续点对会加分；点错扣一条命；凑够 10 个就通关。',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            LxButton.primary(label: '开始', onPressed: onStart),
          ],
        ),
      ),
    );
  }
}

class _LilyPad extends StatelessWidget {
  const _LilyPad({
    super.key,
    required this.text,
    required this.wrong,
    required this.onTap,
  });

  final String text;
  final bool wrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: wrong ? LxColors.starOff : LxColors.correct,
      shape: const StadiumBorder(
        side: BorderSide(color: LxColors.tileEdge, width: 2),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: wrong ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 110, maxWidth: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.bug_report,
                size: 20,
                color: wrong ? LxColors.textSecondary : LxColors.text,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: wrong ? LxColors.textSecondary : LxColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
