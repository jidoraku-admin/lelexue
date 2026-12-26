import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/sort_box_adapter.dart';
import '../domain/sort_box_round.dart';
import 'english_settlement.dart';
import 'finger_hint.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 听词收进盒子（EN-T-394 ②）：听到词，点对应物品，收进所属类别的盒子（显示 5/6）。
/// 物品分堆叠放，只有最上面的能点；点错弹回并提示，不扣分、不限时。
/// 页面只做展示，判定在 [SortBoxRound]；数据沿用单元 guess_sort.json。
class SortBoxPage extends StatefulWidget {
  const SortBoxPage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}guess_sort.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<SortBoxPage> createState() => _SortBoxPageState();
}

class _SortBoxPageState extends State<SortBoxPage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(SortBoxPage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  SortBoxRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _notice;
  bool _finished = false;
  int _plays = 0; // 当前目标词已听遍数（S-76-a 字幕门槛）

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
    final items = sortBoxItemsFromJson(
      data,
      SortBoxPage.unitKeyFor(widget.assetPath),
      setIndex: _seed,
    );
    _round = items == null ? null : SortBoxRound(items: items, seed: _seed);
    _seed++;
    _notice = null;
    _finished = false;
    _sayTarget(fresh: true);
  }

  void _sayTarget({bool fresh = false}) {
    final r = _round;
    final t = r?.target;
    if (fresh) _plays = 0;
    if (r != null && t != null) {
      _plays++;
      _speech.speak(r.items[t].audioId);
    }
  }

  void _tap(int i) {
    final r = _round!;
    final res = r.tap(i);
    setState(() {
      _notice = switch (res) {
        SortMove.bounced => '再听一听这个词，找找看。',
        SortMove.covered => '这件被压住了，先拿上面的。',
        _ => null,
      };
      if (r.isFinished) _finished = true;
    });
    if (res == SortMove.stored) {
      setState(() => _sayTarget(fresh: true));
    }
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
            body: const Center(child: Text('这个单元还没有可玩的听词收纳，敬请期待')),
          );
        }
        if (_finished) {
          final total = r.items.length;
          return EnglishSettlement(
            key: const ValueKey('sort-box-result'),
            firstTryCorrect: (total - r.bounces).clamp(0, total),
            total: total,
            learned: [
              for (final i in r.done)
                SettlementLearnedItem(
                  title: r.items[i].label,
                  explanation:
                      '${r.items[i].label} 放进「${r.items[i].category}」盒',
                ),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final pickable = r.pickable.toSet();
        return LessonScaffold(
          subject: 'english',
          title: '听词收进盒子',
          phase: 1,
          step: r.done.length,
          total: r.items.length,
          onClose: close,
          report: englishReportButton(gameId: 'sort_box'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(child: Text('听到哪个词，就把它收进对应的盒子。')),
                  IconButton(
                    key: const ValueKey('sort-box-replay'),
                    tooltip: '再听一遍',
                    icon: const Icon(Icons.volume_up),
                    onPressed: () => setState(_sayTarget),
                  ),
                ],
              ),
              if (r.target != null)
                AudioCaption(
                  key: const ValueKey('sort-box-audio-caption'),
                  text: r.items[r.target!].label,
                  playedCount: _plays,
                  settings: englishCaptions,
                  resetKey: '${r.done.length}-$_seed',
                ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  for (final c in r.categories)
                    Chip(
                      key: ValueKey('sort-box-box-$c'),
                      label: Text('$c ${r.boxLabel(c)}'),
                      backgroundColor: r.boxFull(c)
                          ? Colors.green.shade100
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var p = 0; p < r.piles.length; p++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _pile(r, p, pickable),
                      ),
                    ),
                ],
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _notice!,
                    key: const ValueKey('sort-box-notice'),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _pile(SortBoxRound r, int p, Set<int> pickable) {
    final pile = r.piles[p];
    if (pile.isEmpty) return const SizedBox(height: 96);
    final top = pile.last;
    final it = r.items[top];
    final hinted = r.hint == top && r.bounces >= 2;
    return Column(
      children: [
        SizedBox(
          height: 80,
          child: FingerHint(
            show: hinted || (r.done.isEmpty && r.bounces == 0 && r.hint == top),
            child: OutlinedButton(
              key: ValueKey('sort-box-item-$top'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(2),
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1A1A1A),
                side: BorderSide(
                  width: hinted ? 3 : 1,
                  color: hinted ? Colors.orange : Colors.blue,
                ),
              ),
              onPressed: pickable.contains(top) ? () => _tap(top) : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  wordPicture(it.label, size: 32),
                  Text(
                    it.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Text(
          '${pile.length} 件',
          style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 12),
        ),
      ],
    );
  }
}
