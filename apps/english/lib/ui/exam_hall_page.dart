import 'package:lelexue_english/ui/en_tile.dart';

import '../feedback_entry.dart';

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart' show BuildResult;
import 'package:shared/widgets/widgets.dart';

import '../data/caption_store.dart';
import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/exam_gloss.dart';
import '../domain/exam_hall_adapter.dart';
import '../domain/exam_hall_round.dart';
import '../domain/unit_loader.dart';
import 'en_sentence_build_view.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

class _ExamData {
  _ExamData(this.exam, this.unitSource, this.unitJson, this.listenPlace);
  final Map<String, dynamic> exam;
  final String unitSource;
  final Map<String, dynamic> unitJson;
  final Map<String, dynamic> listenPlace;
}

/// 考场切磋（R11）：本单元的守关考场，依次用拼词、拼句、摆放完成任务；
/// 通过得一页古籍，没过的式提示「回去温习」，可重修再考。无计时、无排名。
/// 页面只做展示；进度与判定在 [ExamHallRound]，数据在单元数据同目录 exam_hall.json。
/// 听音摆放一式「看字」那一块的最小高度：够放「看字」行和展开的两句整句，展开时下面不跳动。
const double examCaptionMinHeight = 104;

class ExamHallPage extends StatefulWidget {
  const ExamHallPage({super.key, required this.assetPath, this.seed = 0});

  final String assetPath;
  final int seed;

  static String dataPathFor(String assetPath, String file) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}$file';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<ExamHallPage> createState() => _ExamHallPageState();
}

class _ExamHallPageState extends State<ExamHallPage> {
  late final Future<_ExamData> _future = _load();
  final SpeechPlayer _speech = SpeechPlayer();
  _ExamData? _data;
  ExamHallRound? _round;
  int _seed = 0;
  String? _message;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    // 默认（0）每次进来换一批题，不再两局完全一样（EN-T-658）。
    _seed = widget.seed != 0
        ? widget.seed
        : DateTime.now().millisecondsSinceEpoch % 100000;
  }

  @override
  void dispose() {
    _cancelSpeakTimers();
    _speech.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _json(String path) async =>
      jsonDecode(await englishBundle.loadString(path)) as Map<String, dynamic>;

  Future<_ExamData> _load() async {
    final source = await englishBundle.loadString(widget.assetPath);
    return _ExamData(
      await _json(ExamHallPage.dataPathFor(widget.assetPath, 'exam_hall.json')),
      source,
      jsonDecode(source) as Map<String, dynamic>,
      await _json(
        ExamHallPage.dataPathFor(widget.assetPath, 'listen_place.json'),
      ),
    );
  }

  void _start(_ExamData d) {
    _round = examHallFromData(
      examJson: d.exam,
      unitKey: ExamHallPage.unitKeyFor(widget.assetPath),
      unit: const UnitLoader().parse(d.unitSource),
      unitJson: d.unitJson,
      listenPlaceJson: d.listenPlace,
      seed: _seed++,
    );
    _message = null;
    _finished = false;
    _resetListenHelp();
    _speakCurrent();
  }

  /// 「听不清？看文字」（只在听音摆放一式）：点过一次「再听一遍」或错过一次后出现；
  /// 看文字不算错，照样能过关。默认先听，静音的课堂也能靠文字完成。
  int _listenClicks = 0;

  /// 真的点开过「看字」才算看了字（EN-T-648：只是多听几遍不扣一次答对）。
  bool _peeked = false;

  void _resetListenHelp() {
    _listenClicks = 0;
    _peeked = false;
  }

  final List<Timer> _speakTimers = [];

  void _cancelSpeakTimers() {
    for (final t in _speakTimers) {
      t.cancel();
    }
    _speakTimers.clear();
  }

  /// 读本题的音频；摆放的双指令依次读两句（中间隔开一点）。
  void _speakStage(ExamStage s) {
    _cancelSpeakTimers();
    if (s is ListenPlaceStage) {
      final ids = s.round.current.audioIds;
      _speech.speak(ids.first);
      for (var i = 1; i < ids.length; i++) {
        final id = ids[i];
        _speakTimers.add(
          Timer(Duration(milliseconds: 2400 * i), () {
            if (mounted) _speech.speak(id);
          }),
        );
      }
      return;
    }
    _speech.speak(_audio(s));
  }

  /// 当前题要读的音频文本（拼词读词、拼句读句、摆放读指令）。
  void _speakCurrent() {
    final r = _round;
    if (r == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _round == r && !_finished) _speakStage(r.stage);
    });
  }

  String _audio(ExamStage s) {
    if (s is WordDragStage) return s.round.current.audioId;
    if (s is SentenceBlocksStage) return s.round.current.audioId;
    if (s is ListenPlaceStage) return s.round.current.audioId;
    return '';
  }

  void _afterSubmit(BuildResult result) {
    final r = _round!;
    final s = r.stage;
    // 听音摆放：点过「再听一遍」就能看整句文字，照着摆不算一次答对（EN-T-556）。
    final ok = s is ListenPlaceStage
        ? s.round.noteResult(result.completed, usedText: _peeked)
        : s.noteResult(result.completed);
    setState(() {
      _message = ok
          ? '对了！'
          : s.justSimplified
          ? '换个简单点的：已经帮你减轻了一点。'
          : '再试一次，对的部分留着，不扣分。';
    });
    if (ok) _speakStage(s);
  }

  void _next() {
    final r = _round!;
    final s = r.stage;
    setState(() {
      _message = null;
      _resetListenHelp();
      if (r.isFinished) {
        _finished = true;
      } else if (s.isFinished) {
        r.nextStage();
      } else {
        s.next();
      }
    });
    if (!_finished) _speakCurrent();
  }

  String _hint(ExamStage s) {
    if (s is WordDragStage) {
      // 释义括号里的例句（如 help us）会把答案写出来，题干只取括号前的中文。
      final zh = s.round.current.zh.split(RegExp(r'[（(]')).first;
      return '听词，把拼块拖进空格拼出来：$zh';
    }
    if (s is SentenceBlocksStage) return '把词块拖进空格，拼成一句话';
    if (s is ListenPlaceStage) {
      // 不再把位置名一个个列在题面上（列出来就能对着中文答，不用听）；位置名只在场景里的格子上。
      return s.round.current.also == null
          ? '听句子，拿一张牌（牌都一样）放到对应的位置上（只放一张）'
          : '听两句句子，拿两张牌（牌都一样），分别放到对应的两个位置上';
    }
    return '';
  }

  Widget _result(ExamHallRound r, VoidCallback close) {
    if (r.passed) {
      final total = r.stages.fold<int>(0, (a, e) => a + e.total);
      return EnglishSettlement(
        key: const ValueKey('exam-hall-result'),
        firstTryCorrect: r.stages.fold<int>(0, (a, e) => a + e.cleanItems),
        total: total,
        learned: [
          if (r.learned.isEmpty && r.scrollTitle.isNotEmpty)
            SettlementLearnedItem(
              title: r.scrollTitle,
              explanation: r.scrollText.isNotEmpty
                  ? r.scrollText
                  : r.scrollTitle,
            ),
          for (final n in r.learned)
            SettlementLearnedItem(
              title: n,
              explanation: examLearnedExplanation(
                n,
                unitJson: _data!.unitJson,
                listenPlaceJson: _data!.listenPlace,
                unitKey: ExamHallPage.unitKeyFor(widget.assetPath),
              ),
            ),
        ],
        onReplay: () => setState(() => _start(_data!)),
        onBack: close,
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '还差一点点，重修再考',
                key: ValueKey('exam-hall-retake-title'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '回去温习：${r.reviewMoves.join('、')}',
                key: const ValueKey('exam-hall-review'),
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 18),
              ),
              const SizedBox(height: 24),
              LxButton.primary(
                key: const ValueKey('exam-hall-retake'),
                label: '重修再考',
                onPressed: () => setState(() => _start(_data!)),
              ),
              TextButton(onPressed: close, child: const Text('先回去温习')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ExamData>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return const LxEmptyState(message: '这个单元的考场题还在整理中');
        }
        if (!snap.hasData) return const LxLoadingView();
        if (_data == null) {
          _data = snap.data;
          _start(_data!);
        }
        final r = _round;
        if (r == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackButton()),
            body: const Center(child: Text('这个单元还没有考场，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (_finished) return _result(r, close);
        final s = r.stage;
        final last = s.isFinished;
        return LessonScaffold(
          subject: 'english',
          title: '考场切磋',
          phase: 1,
          // 进度按真正要做的题数算（各式题数不同，不再写成「第N/3题」）。
          step:
              r.stages.take(r.stageIndex).fold<int>(0, (a, e) => a + e.total) +
              s.index,
          total: r.stages.fold<int>(0, (a, e) => a + e.total),
          onClose: close,
          report: englishReportButton(gameId: 'exam_hall'),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${r.examiner.isEmpty ? '考官' : r.examiner}：第 ${r.stageIndex + 1} 式 · ${s.move}',
                  key: const ValueKey('exam-hall-stage'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: LxTheme.fontFamily,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _hint(s),
                  key: const ValueKey('exam-hall-hint'),
                  textAlign: TextAlign.center,
                ),
                TextButton.icon(
                  key: const ValueKey('exam-hall-listen'),
                  onPressed: () {
                    setState(() => _listenClicks++);
                    _speakStage(s);
                  },
                  icon: const Icon(Icons.volume_up),
                  label: const Text('再听一遍'),
                ),
                if (s is ListenPlaceStage)
                  // 给「看字」行和展开的整句留出固定高度：点「看字」展开时槽位和牌不跳动，
                  // 学生已经按旧位置伸手拖放时不会落空（EN-T-564）。
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: examCaptionMinHeight,
                    ),
                    child: Listener(
                      onPointerUp: (_) {
                        if (_listenClicks >= 1) _peeked = true;
                      },
                      child: AudioCaption(
                        key: const ValueKey('exam-hall-audio-caption'),
                        text: s.round.current.fullPrompt,
                        // 进题自动读一遍，再加上点「再听一遍」的次数（S-76-a：听满两遍才可看字）。
                        playedCount: _listenClicks + 1,
                        settings: englishCaptions,
                        resetKey: '${r.stageIndex}-${s.index}-$_seed',
                      ),
                    ),
                  ),
                EnDragScope(
                  child: EnSentenceBuildView(
                    key: ValueKey(
                      'exam-hall-${r.stageIndex}-${s.index}-${s.engine.hashCode}',
                    ),
                    engine: s.engine,
                    submitLabel: '检查',
                    undoLabel: '撤回',
                    clearLabel: '清空',
                    onSubmitted: _afterSubmit,
                  ),
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _message!,
                      key: const ValueKey('exam-hall-notice'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (s.itemDone)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: LxButton.primary(
                      key: const ValueKey('exam-hall-next'),
                      label: r.isFinished
                          ? '看结果'
                          : last
                          ? '下一式'
                          : '下一题',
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
