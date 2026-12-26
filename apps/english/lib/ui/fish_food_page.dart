import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/fish_food_adapter.dart';
import '../domain/fish_food_round.dart';
import 'english_settlement.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 捞食材（EN-T-394 ③）：听到食物词，从锅里捞出对应食材。
/// 捞错放回并提示，不扣分、不限时；页面只做展示，判定在 [FishFoodRound]。
class FishFoodPage extends StatefulWidget {
  const FishFoodPage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  @override
  State<FishFoodPage> createState() => _FishFoodPageState();
}

class _FishFoodPageState extends State<FishFoodPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(widget.assetPath)
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  FishFoodRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _notice;
  bool _finished = false;
  int _misses = 0;
  int _firstTry = 0;

  /// 听力辅助（EN-T-467）：当前这个词已听的遍数与对应下标，字幕由共通 AudioCaption 控制。
  int _listens = 0;
  int? _listenTarget;

  @override
  void initState() {
    super.initState();
    _seed = widget.seed;
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  void _start(Map<String, dynamic> data) {
    final items = foodItemsFromJson(data);
    _round = items == null ? null : FishFoodRound(items: items, seed: _seed);
    _seed++;
    _notice = null;
    _finished = false;
    _misses = 0;
    _firstTry = 0;
    _listenTarget = null;
    _sayTarget();
  }

  void _sayTarget() {
    final r = _round;
    final t = r?.target;
    if (r != null && t != null) {
      if (_listenTarget != t) {
        _listenTarget = t;
        _listens = 0;
      }
      _listens++;
      _speech.speak(r.pot[t].audioId);
    }
  }

  void _fish(int i) {
    final r = _round!;
    final res = r.fish(i);
    setState(() {
      if (res == FishMove.released) _misses++;
      if (res == FishMove.caught) {
        if (_misses == 0) _firstTry++;
        _misses = 0;
      }
      _notice = res == FishMove.released ? '捞错了，放回锅里，再听一遍。' : null;
      if (res == FishMove.caught && r.isFinished) _finished = true;
    });
    if (res != FishMove.ignored) _sayTarget();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('加载失败：${snap.error}'));
        if (!snap.hasData) return const LxLoadingView();
        if (_data == null) {
          _data = snap.data;
          _start(_data!);
        }
        final r = _round;
        void close() => Navigator.of(context).maybePop();
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可玩的捞食材，敬请期待')),
          );
        }
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('fish-food-result'),
            firstTryCorrect: _firstTry,
            total: r.total,
            learned: [
              for (final w in r.learned)
                SettlementLearnedItem(title: w, explanation: '捞出的食材：$w'),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final hint = _misses >= 2 ? r.hint : null;
        final fingerAt =
            hint ?? (r.caught == 0 && _misses == 0 ? r.hint : null);
        return LessonScaffold(
          subject: 'english',
          title: '捞食材',
          phase: 1,
          step: r.caught,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'fish_food'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('听到词，把对应的食材捞出来。', textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Center(
                child: IconButton(
                  key: const ValueKey('fish-food-replay'),
                  icon: const Icon(Icons.volume_up),
                  onPressed: () => setState(_sayTarget),
                ),
              ),
              if (r.target != null)
                AudioCaption(
                  key: const ValueKey('fish-food-caption'),
                  text: r.pot[r.target!].label,
                  playedCount: _listens,
                  settings: englishCaptions,
                  resetKey: '${r.caught}-$_seed',
                ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < r.pot.length; i++)
                    if (!r.caughtSet.contains(i))
                      FingerHint(
                        show: fingerAt == i,
                        child: OutlinedButton(
                          key: ValueKey('fish-food-item-$i'),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              width: hint == i ? 3 : 1,
                              color: hint == i ? Colors.orange : Colors.blue,
                            ),
                          ),
                          onPressed: () => _fish(i),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: wordPicture(r.pot[i].label, size: 56),
                          ),
                        ),
                      ),
                ],
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _notice!,
                    key: const ValueKey('fish-food-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
