import 'dart:convert';

import 'en_content_width.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/treasure_match_round.dart';
import '../feedback_entry.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';
import 'word_icon.dart';

/// 寻宝配对（EN-T-642 重做）：宝藏地图分两站，每站摆 9 张图。
/// 第一站「听音找宝」听一个词，点出对应的图；第二站「看词找宝」看英文词，点出对应的图。
/// 点对挖出宝石，点错这张图盖上排除（不扣分），错满两次亮出正确的一张。
class TreasureMatchPage extends StatefulWidget {
  const TreasureMatchPage({
    super.key,
    required this.assetPath,
    this.dataSource,
    this.unitSource,
    this.seed,
  });

  final String assetPath;

  /// 测试可直接传入 treasure_match.json 与单元 json 原文。
  final String? dataSource;
  final String? unitSource;
  final int? seed;

  static String dataPathFor(String unitAssetPath) =>
      '${unitAssetPath.substring(0, unitAssetPath.lastIndexOf('/') + 1)}treasure_match.json';

  static String unitKeyFor(String unitAssetPath) => unitAssetPath
      .substring(unitAssetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<TreasureMatchPage> createState() => _TreasureMatchPageState();
}

class _TreasureMatchPageState extends State<TreasureMatchPage> {
  TreasureMatchRound? _round;
  List<MatchWord> _pool = const [];

  /// 图下加中文小标（家人图、数字图只靠图分不清，EN-T-654）。
  bool caption = false;
  bool _loaded = false;
  String _note = '';
  final SpeechPlayer _speech = SpeechPlayer();
  late int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _speech.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    var pool = <MatchWord>[];
    try {
      final src =
          widget.dataSource ??
          await englishBundle.loadString(
            TreasureMatchPage.dataPathFor(widget.assetPath),
          );
      final unitSrc =
          widget.unitSource ?? await englishBundle.loadString(widget.assetPath);
      final unit = jsonDecode(unitSrc) as Map<String, dynamic>;
      final zh = {
        for (final w in (unit['words'] as List? ?? const []))
          '${(w as Map)['en']}': '${w['zh']}',
      };
      caption =
          ((jsonDecode(src) as Map)['units']
              as Map?)?[TreasureMatchPage.unitKeyFor(
            widget.assetPath,
          )]?['caption'] ==
          true;
      pool = treasureWordsFromJson(
        jsonDecode(src) as Map<String, dynamic>,
        zh,
        TreasureMatchPage.unitKeyFor(widget.assetPath),
      );
    } catch (_) {
      // 该单元没有宝藏地图：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _pool = pool;
      _round = pool.length >= 9
          ? TreasureMatchRound(pool: pool, seed: _seed++)
          : null;
      _loaded = true;
    });
    _speakTarget();
  }

  void _speakTarget() {
    final r = _round;
    if (r == null || r.finished || r.phase.mode != TreasureMode.hear) return;
    _speech.speak(r.target.en);
  }

  void _tap(String en) {
    final r = _round!;
    final phaseBefore = r.phaseIndex;
    final v = r.pick(en);
    if (v == TreasurePick.ignored) return;
    setState(() {
      if (v == TreasurePick.right) {
        if (r.finished) {
          _note = '';
        } else if (r.phaseIndex != phaseBefore) {
          _note = '第一站完成！第二站：看着英文词，找出对应的图。';
        } else {
          _note = '挖到宝石了！';
        }
      } else {
        _note = r.hinting ? '亮出来了：金框里的就是它，点一下。' : '不是这张，把它盖上，再找找。';
      }
    });
    if (v == TreasurePick.right) {
      _speakTarget();
    } else if (_round!.phase.mode == TreasureMode.hear) {
      _speech.speak(_round!.target.en);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('寻宝配对'),
        actions: [englishReportButton(gameId: 'treasure')],
      ),
      body: EnContentWidth(
        child: !_loaded
            ? const LxLoadingView()
            : r == null
            ? const Center(
                key: Key('treasure-empty'),
                child: Text('这个单元暂时没有宝藏'),
              )
            : r.finished
            ? _result(r)
            : _map(r),
      ),
    );
  }

  Widget _result(TreasureMatchRound r) => EnglishSettlement(
    key: const Key('treasure-result'),
    firstTryCorrect: r.firstTryCorrect,
    total: r.total,
    learned: [
      for (final w in r.learned)
        SettlementLearnedItem(title: w.en, explanation: w.zh),
    ],
    onReplay: () {
      setState(() {
        _round = TreasureMatchRound(pool: _pool, seed: _seed++);
        _note = '';
      });
      _speakTarget();
    },
    onBack: () => Navigator.of(context).maybePop(),
  );

  Widget _map(TreasureMatchRound r) {
    final theme = Theme.of(context);
    final hear = r.phase.mode == TreasureMode.hear;
    final goal = r.target;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '第 ${r.phaseIndex + 1} 站 · ${hear ? '听音找宝' : '看词找宝'}　宝石 ${r.foundCount}/${r.total}',
            key: const Key('treasure-progress'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          LxCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (hear)
                  const Text('听一听，点出你听到的那张图', key: Key('treasure-goal'))
                else
                  Text(
                    goal.en,
                    key: const Key('treasure-goal'),
                    style: theme.textTheme.headlineMedium,
                  ),
                const SizedBox(height: 8),
                LxButton.secondary(
                  key: const Key('treasure-play'),
                  label: '听一听',
                  expand: false,
                  onPressed: () => _speech.speak(goal.en),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [for (final w in r.phase.tiles) _tile(r, w)],
          ),
          if (_note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _note,
              key: const Key('treasure-note'),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(TreasureMatchRound r, MatchWord w) {
    final found = r.isFound(w.en);
    final covered = r.isCovered(w.en);
    final hint = r.hinting && w.en == r.target.en;
    return InkWell(
      key: Key('treasure-tile-${w.en}'),
      onTap: found || covered ? null : () => _tap(w.en),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 96,
        height: 96,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: found
              ? const Color(0xFFB3E5FC)
              : covered
              ? const Color(0xFFBDBDBD)
              : const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hint ? const Color(0xFFFFB300) : const Color(0xFFD7CCC8),
            width: hint ? 4 : 2,
          ),
        ),
        child: covered
            ? const Center(child: Icon(Icons.close, size: 36))
            : caption
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  wordArtPicture(w.en, size: 54),
                  const SizedBox(height: 2),
                  Text(
                    w.zh,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: LxTheme.fontFamily,
                      fontSize: 14,
                    ),
                  ),
                ],
              )
            : wordArtPicture(w.en, size: 72),
      ),
    );
  }
}
