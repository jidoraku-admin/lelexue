import '../feedback_entry.dart';

import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/read_along_score_adapter.dart';
import '../domain/read_along_score_round.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 整句跟读加反馈（R10）：听示范 → 读一句 → 端上识别后给「像几成」的鼓励反馈。
/// 页面只做展示；进度在 [ReadAlongScoreRound]，评分由共通 [ReadAlongService]（识别只在设备上，
/// 录音不出设备、不保存）。[service] 为空或本机不能打分时，退回「听示范、自己点读好了」，不评分。
/// 不扣分、不排名、无倒计时。数据在 assetPath 同目录的 read_along_score.json。
class ReadAlongScorePage extends StatefulWidget {
  const ReadAlongScorePage({
    super.key,
    required this.assetPath,
    this.service,
    this.seed = 0,
    this.onGuardianAuthorize,
    this.userId,
    this.storage,
  });

  /// 有学生 UserId 时，一局结束把已学句子写入共通进度（scope `english.read_along_score`）。
  final UserId? userId;

  /// 进度存储；为空用 [ProgressStorageHolder.current]。
  final ProgressStorage? storage;

  final String assetPath;
  final ReadAlongService? service;

  /// 未授权时给家长的入口：返回 true 表示家长已授权，页面重新检查是否能打分。
  final Future<bool> Function()? onGuardianAuthorize;
  final int seed;

  static String dataPathFor(String assetPath) =>
      '${assetPath.substring(0, assetPath.lastIndexOf('/') + 1)}read_along_score.json';

  static String unitKeyFor(String assetPath) => assetPath
      .substring(assetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<ReadAlongScorePage> createState() => _ReadAlongScorePageState();
}

class _ReadAlongScorePageState extends State<ReadAlongScorePage> {
  late final Future<Map<String, dynamic>> _future = englishBundle
      .loadString(ReadAlongScorePage.dataPathFor(widget.assetPath))
      .then((s) => jsonDecode(s) as Map<String, dynamic>);
  final SpeechPlayer _speech = SpeechPlayer();
  ReadAlongScoreRound? _round;
  Map<String, dynamic>? _data;
  Map<String, String> _tierTexts = const {};
  ReadAlongAvailability _avail = ReadAlongAvailability.unsupported;
  bool _listening = false;
  String? _message;
  int _seed = 0;
  bool _saved = false;

  // 没有设备识别时的「听后复述→选句子」：读完再选刚才听到的是哪一句，选错不扣分，错两次先记住并往下。
  bool _showOptions = false;
  int _misses = 0;

  List<ReadAlongScoreItem> _optionsFor(ReadAlongScoreRound r) {
    final others = [
      for (final i in r.items)
        if (i.id != r.current.id) i,
    ]..shuffle(Random(_seed * 31 + r.index));
    return [r.current, ...others.take(2)]
      ..shuffle(Random(_seed * 17 + r.index));
  }

  void _pick(ReadAlongScoreRound r, ReadAlongScoreItem o) {
    setState(() {
      if (o.id == r.current.id) {
        r.confirmSelf();
        _message = null;
        _showOptions = false;
        _misses = 0;
        return;
      }
      r.noteMiss();
      _misses++;
      if (_misses >= 2) {
        final cur = r.current;
        r.confirmSelf();
        _message = '先记住这句：${cur.en}（${cur.zh}），下一句继续。';
        _showOptions = false;
        _misses = 0;
      } else {
        _message = '不是这句，再听一遍示范，再选。';
      }
    });
  }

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

  Future<void> _start(Map<String, dynamic> data) async {
    final items = readAlongScoreItemsFromJson(
      data,
      ReadAlongScorePage.unitKeyFor(widget.assetPath),
      seed: _seed++,
    );
    _tierTexts = readAlongTierTextsFromJson(data);
    _round = items.isEmpty ? null : ReadAlongScoreRound(items);
    _saved = false;
    _message = null;
    _showOptions = false;
    _misses = 0;
    final s = widget.service;
    _avail = ReadAlongAvailability.unsupported;
    if (s == null) return;
    final a = await s.availability();
    if (!mounted) return;
    setState(() => _avail = a);
  }

  /// 一局结束写一次进度：只存已学句子 id 与首次读像的数量，不含录音与成绩排名。
  Future<void> _saveProgress(ReadAlongScoreRound r) async {
    final uid = widget.userId;
    if (_saved || uid == null) return;
    _saved = true;
    final storage = widget.storage ?? ProgressStorageHolder.current;
    final key = ProgressKey(
      subject: SubjectCode.english,
      userId: uid,
      scope: 'english.read_along_score',
    );
    try {
      final old = await storage.read(key);
      final prev = old == null
          ? <String, dynamic>{}
          : jsonDecode(old) as Map<String, dynamic>;
      final unit = ReadAlongScorePage.unitKeyFor(widget.assetPath);
      final done = <String>{
        ...((prev[unit] as List?)?.cast<String>() ?? const <String>[]),
        for (final s in r.learned) s.id,
      };
      prev[unit] = done.toList()..sort();
      await storage.write(key, jsonEncode(prev));
    } catch (_) {
      // 存不下不影响结算页，下一局再写。
      _saved = false;
    }
  }

  Future<void> _authorize() async {
    final ok = await widget.onGuardianAuthorize!();
    if (!ok || !mounted) return;
    final a = await widget.service!.availability();
    if (!mounted) return;
    setState(() => _avail = a);
  }

  String _textFor(ReadAlongTier t) =>
      _tierTexts[t.name] ?? ReadAlongTexts.encouragement[t]!;

  Future<void> _score() async {
    final r = _round!;
    setState(() {
      _listening = true;
      _message = null;
    });
    ReadAlongResult? res;
    try {
      res = await widget.service!.scoreSentence(r.current.en);
    } catch (_) {
      res = null;
    }
    if (!mounted) return;
    setState(() {
      _listening = false;
      if (res == null) {
        _avail = ReadAlongAvailability.offlineUnavailable;
        _message = ReadAlongTexts.offlineHint;
      } else {
        r.submit(res);
        _message = _textFor(res.tier);
      }
    });
  }

  String? get _hint => switch (_avail) {
    ReadAlongAvailability.available => null,
    ReadAlongAvailability.offlineUnavailable => ReadAlongTexts.offlineHint,
    ReadAlongAvailability.notAuthorized => '需要家长在家长页同意后才能打分，先听一听、跟着读吧。',
    ReadAlongAvailability.unsupported => ReadAlongTexts.unsupportedHint,
  };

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
            body: const Center(child: Text('这个单元还没有可跟读的句子，敬请期待')),
          );
        }
        void close() => Navigator.of(context).maybePop();
        if (r.finished) {
          _saveProgress(r);
          return EnglishSettlement(
            key: const ValueKey('read-along-score-result'),
            firstTryCorrect: r.firstTryCorrect,
            total: r.total,
            learned: [
              for (final s in r.learned)
                SettlementLearnedItem(title: s.en, explanation: s.zh),
            ],
            onReplay: () {
              _start(_data!);
              setState(() {});
            },
            onBack: close,
          );
        }
        final item = r.current;
        final canScore = _avail == ReadAlongAvailability.available;
        return LessonScaffold(
          subject: 'english',
          title: '整句跟读',
          phase: 1,
          step: r.index,
          total: r.total,
          onClose: close,
          report: englishReportButton(gameId: 'read_along_score'),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                canScore ? item.en : '听一听，再大声跟着读一遍',
                key: const Key('ras-sentence'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (canScore && item.zh.isNotEmpty)
                Text(item.zh, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              LxButton.secondary(
                key: const Key('ras-model'),
                label: '听示范',
                onPressed: () => _speech.speak(item.en),
              ),
              const SizedBox(height: 8),
              if (canScore)
                LxButton.primary(
                  key: const Key('ras-record'),
                  label: _listening ? '正在听你读…' : '开始跟读',
                  onPressed: _listening ? null : _score,
                )
              else if (!_showOptions)
                LxButton.primary(
                  key: const Key('ras-self'),
                  label: '我读好了，选一选',
                  onPressed: () => setState(() {
                    _showOptions = true;
                    _message = null;
                  }),
                )
              else ...[
                const Text('刚才听到的是哪一句？', key: Key('ras-pick-title')),
                const SizedBox(height: 8),
                for (final o in _optionsFor(r))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: LxButton.secondary(
                      key: Key('ras-opt-${o.id}'),
                      label: o.en,
                      onPressed: () => _pick(r, o),
                    ),
                  ),
              ],
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _message!,
                    key: const Key('ras-feedback'),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (r.lastResult case final res?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '像 ${res.matchTenths} 成',
                    key: const Key('ras-tenths'),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (_hint != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_hint!, key: const Key('ras-hint')),
                ),
              if (_avail == ReadAlongAvailability.notAuthorized &&
                  widget.onGuardianAuthorize != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: LxButton.secondary(
                    key: const Key('ras-authorize'),
                    label: '请家长授权',
                    onPressed: _authorize,
                  ),
                ),
              const SizedBox(height: 12),
              const Text('声音只在这台设备上处理，不上传、不保存。'),
            ],
          ),
        );
      },
    );
  }
}
