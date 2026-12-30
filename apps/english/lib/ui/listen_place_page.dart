import 'exam_hall_page.dart' show examCaptionMinHeight;

import 'dart:async';

import 'package:lelexue_english/ui/en_tile.dart';

import 'en_drag_build_view.dart';
import 'word_icon.dart';

import '../feedback_entry.dart';

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/listen_place_adapter.dart';
import '../domain/listen_place_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 听音摆放（R3）：听指令，把物品拖到场景里的对应位置；摆错位置看得见，可无限重摆。
/// 页面只做展示；进度与判定在 [ListenPlaceRound]，引擎与界面用共通 DragBuildEngine / DragBuildView。
/// [assetPath] 为单元数据路径（如 assets/data/pep/unit1.json），场景数据在同目录 listen_place.json。
class ListenPlacePage extends StatefulWidget {
  const ListenPlacePage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  /// 同目录的场景数据路径。
  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}listen_place.json';

  /// 单元键，如 unit1。
  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<ListenPlacePage> createState() => _ListenPlacePageState();
}

class _ListenPlacePageState extends State<ListenPlacePage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(ListenPlacePage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  ListenPlaceRound? _round;
  Map<String, dynamic>? _data;
  int _seed = 0;
  String? _message;
  bool _finished = false;

  /// 听力辅助：本题已听的遍数；字幕由共通 AudioCaption 控制（听满两遍才可看字，S-76-a）。
  int _listens = 0;

  /// 点了喇叭并等够一句话的时间才算「听完」，才开放摆放（点一下就解锁太容易绕过）。
  static Duration heardDelay = const Duration(milliseconds: 1600);
  bool _heard = false;
  Timer? _heardTimer;
  final List<Timer> _speakTimers = [];

  /// 答错后才给图提示：没听就不能靠看图配对。
  bool _hintPictures = false;

  /// 本题真的点开过「看字」才算看了字（EN-T-648：只是多听几遍不再算看字，不扣一次答对）。
  bool _peeked = false;

  @override
  void initState() {
    super.initState();
    _seed = widget.seed;
  }

  @override
  void dispose() {
    _heardTimer?.cancel();
    for (final t in _speakTimers) {
      t.cancel();
    }
    _speech.dispose();
    super.dispose();
  }

  void _start(Map<String, dynamic> data) {
    final items = listenPlaceItemsFromJson(
      data,
      ListenPlacePage.unitKeyFor(widget.assetPath),
      seed: _seed++,
      doubled: true,
    );
    _round = items.isEmpty ? null : ListenPlaceRound(items: items, seed: _seed);
    _message = null;
    _finished = false;
    _listens = 0;
    _peeked = false;
    _hintPictures = false;
    if (_round != null) {
      // 第一题自动放一遍，但不记数：网页要点一下才允许播放，学生点喇叭听过后才能摆。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _round != null) _speakAll(_round!.current);
      });
    }
  }

  /// 依次播放本题的指令（双指令两句，中间隔开一点）。
  void _speakAll(ListenPlaceItem item) {
    final ids = item.audioIds;
    for (final t in _speakTimers) {
      t.cancel();
    }
    _speakTimers.clear();
    _speech.speak(ids.first);
    for (var i = 1; i < ids.length; i++) {
      final id = ids[i];
      _speakTimers.add(
        Timer(Duration(milliseconds: 2400 * i), () {
          if (mounted && _round?.current == item) _speech.speak(id);
        }),
      );
    }
  }

  /// 播放本题指令并记一遍。
  void _listen() {
    final r = _round;
    if (r == null) return;
    _speakAll(r.current);
    _heardTimer?.cancel();
    _heardTimer = Timer(heardDelay * r.current.audioIds.length, () {
      if (mounted) setState(() => _heard = true);
    });
    setState(() {
      _listens++;
      _heard = false;
    });
  }

  void _afterSubmit(BuildResult result) {
    final r = _round!;
    // 一张牌都没放进格子就点检查：提示怎么摆，不算答错。
    if (!result.completed && r.engine.placements.isEmpty) {
      setState(() => _message = '先把牌放进格子，再点检查。');
      return;
    }
    final ok = r.noteResult(result.completed, usedText: _peeked);
    setState(() {
      if (!ok) _hintPictures = true;
      _message = ok
          ? '摆对了！${r.current.fullPrompt}'
          : r.justSimplified
          ? '换个简单点的：干扰的物品已经拿走了。'
          : '位置不对，再听一遍指令，重新摆一摆。';
    });
    if (ok) _speakAll(r.current);
  }

  void _next() {
    final r = _round!;
    setState(() {
      if (r.isFinished) {
        _finished = true;
      } else {
        r.next();
        _message = null;
        _listens = 0;
        _peeked = false;
        _heard = false;
        _hintPictures = false;
      }
    });
    if (!_finished) _listen();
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
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有可摆的场景，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) {
          return EnglishSettlement(
            key: const ValueKey('listen-place-result'),
            firstTryCorrect: r.firstTryCorrect.clamp(0, r.total),
            total: r.total,
            learned: [
              for (final s in r.learned)
                SettlementLearnedItem(title: s.item, explanation: s.prompt),
            ],
            onReplay: () => setState(() => _start(_data!)),
            onBack: close,
          );
        }
        final item = r.current;
        // 提示语和声音一致：整句题写「句子」，单词题写「单词」（总监 12-30 定）。
        final isWord = !item.fullPrompt.trim().contains(' ');
        final kind = isWord ? '单词' : '句子';
        return LessonScaffold(
          subject: 'english',
          title: '听音摆放',
          phase: 1,
          // EN-T-505：摆对这一题后进度就加一（原来摆对了还显示 0/N）。
          step: r.index + (r.itemDone ? 1 : 0),
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'listen_place'),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  item.also == null
                      ? '听$kind：拿一张牌（牌都一样）放到对应的位置上（只放一张）'
                      : '听两句指令，拿两张牌（牌都一样），分别放到对应的两个位置上',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 18,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('listen-place-listen'),
                  onPressed: _listen,
                  icon: const Icon(Icons.volume_up),
                  label: Text('再听一遍$kind'),
                ),
                if (r.itemDone)
                  Text(
                    item.fullPrompt,
                    key: const ValueKey('listen-place-caption'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  // 看字展开时不推动下面的槽位和牌（与考场一致，EN-T-564）。
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height < 700
                          ? 64
                          : examCaptionMinHeight,
                    ),
                    child: Listener(
                      key: const ValueKey('listen-place-caption-peek'),
                      // 「看字」按钮只在听满遍数后才出现；点到它就记为看过字。
                      onPointerUp: (_) {
                        if (_listens >= 2 && !_peeked) _peeked = true;
                      },
                      child: AudioCaption(
                        key: const ValueKey('listen-place-audio-caption'),
                        text: item.fullPrompt,
                        playedCount: _listens,
                        settings: englishCaptions,
                        resetKey: '${r.index}-$_seed',
                      ),
                    ),
                  ),
                if (!_heard && !r.itemDone)
                  Text(
                    _listens == 0 ? '先点喇叭听$kind，听完再摆' : '正在听……听完就能摆了',
                    key: ValueKey('listen-place-listen-first'),
                    textAlign: TextAlign.center,
                  ),
                IgnorePointer(
                  key: const ValueKey('listen-place-gate'),
                  ignoring: !_heard && !r.itemDone,
                  child: Opacity(
                    opacity: !_heard && !r.itemDone ? 0.45 : 1,
                    child: EnDragScope(
                      child: EnBuildView(
                        key: ValueKey(
                          'listen-place-${r.index}-${r.engine.hashCode}',
                        ),
                        engine: r.engine,
                        submitLabel: '检查',
                        undoLabel: '撤回',
                        clearLabel: '清空',
                        tapSelects: true,
                        partPicture: (id) =>
                            const Icon(Icons.touch_app, size: 30),
                        slotPicture: (slot) => _hintPictures || r.itemDone
                            ? wordArtPicture(slot.id, size: 38)
                            : const SizedBox(height: 38),
                        onSubmitted: _afterSubmit,
                        onChanged: () {
                          if (_message != null && !r.itemDone) {
                            setState(() => _message = null);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_message!, textAlign: TextAlign.center),
                  ),
                if (r.itemDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LxButton.primary(
                      key: const ValueKey('listen-place-next'),
                      label: r.isFinished ? '看结果' : '下一题',
                      onPressed: _next,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
