import 'dart:convert';

import 'en_content_width.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../data/english_assets.dart';
import '../data/speech_player.dart';
import '../domain/ruin_fix_round.dart';
import '../feedback_entry.dart';
import 'english_settlement.dart';
import 'lx_loading_view.dart';

/// 遗迹修复（EN-T-622 重做）：石板上的短对话缺了 1–2 句，
/// 选中缺口，再从候选句里选回正确的一句（候选里有干扰句）。放错只提示，不亮答案。
class RuinFixPage extends StatefulWidget {
  const RuinFixPage({
    super.key,
    required this.assetPath,
    this.dataSource,
    this.seed,
  });

  final String assetPath;

  /// 测试可直接传入数据原文；为空时按 assetPath 同目录的 ruin_fix.json 读取。
  final String? dataSource;
  final int? seed;

  static String dataPathFor(String unitAssetPath) =>
      '${unitAssetPath.substring(0, unitAssetPath.lastIndexOf('/') + 1)}ruin_fix.json';

  static String unitKeyFor(String unitAssetPath) => unitAssetPath
      .substring(unitAssetPath.lastIndexOf('/') + 1)
      .replaceAll('.json', '');

  @override
  State<RuinFixPage> createState() => _RuinFixPageState();
}

class _RuinFixPageState extends State<RuinFixPage> {
  RuinFixRound? _round;
  bool _loaded = false;
  String _note = '';
  final SpeechPlayer _speech = SpeechPlayer();
  List<RuinSlab> _slabs = const [];
  late int _seed = widget.seed ?? DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var slabs = <RuinSlab>[];
    try {
      final src =
          widget.dataSource ??
          await englishBundle.loadString(
            RuinFixPage.dataPathFor(widget.assetPath),
          );
      slabs = ruinSlabsFromJson(
        jsonDecode(src) as Map<String, dynamic>,
        RuinFixPage.unitKeyFor(widget.assetPath),
      );
    } catch (_) {
      // 该单元没有石板数据：显示「暂无」。
    }
    if (!mounted) return;
    setState(() {
      _slabs = slabs;
      _round = RuinFixRound(slabs, seed: _seed++);
      _loaded = true;
    });
  }

  void _place(String c) {
    final r = _round!;
    final v = r.place(c);
    if (v == RuinPick.ignored) return;
    _speech.speak(c);
    setState(() {
      _note = v == RuinPick.correct
          ? (r.slabDone ? '石板修好了！' : '这句放对了，再补下一个缺口。')
          : '这句放在这里不合适，再想想上下文：缺口前面那句在问什么、说什么。';
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _round;
    return Scaffold(
      appBar: AppBar(
        title: const Text('遗迹修复'),
        actions: [englishReportButton(gameId: 'ruin')],
      ),
      body: EnContentWidth(
        child: !_loaded
            ? const LxLoadingView()
            : r!.slabs.isEmpty
            ? const Center(key: Key('ruin-empty'), child: Text('这个单元暂时没有石板'))
            : r.finished
            ? _result(r)
            : _slabView(r),
      ),
    );
  }

  Widget _result(RuinFixRound r) => EnglishSettlement(
    key: const Key('ruin-result'),
    firstTryCorrect: r.cleanCount,
    total: r.total,
    learned: [
      for (final s in r.slabs)
        SettlementLearnedItem(
          title: s.title,
          explanation: [for (final g in s.gaps) s.lines[g]].join(' '),
        ),
    ],
    onReplay: () => setState(() {
      _round = RuinFixRound(_slabs, seed: _seed++);
      _note = '';
    }),
    onBack: () => Navigator.of(context).maybePop(),
  );

  Widget _slabView(RuinFixRound r) {
    final s = r.slab!;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '石板 ${r.index + 1} / ${r.total}：${s.title}',
            key: const Key('ruin-progress'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text('石板缺了几句话。点一个缺口，再从下面选回正确的一句；里面混了不属于这里的句子。'),
          const SizedBox(height: 12),
          for (var i = 0; i < s.lines.length; i++) _line(r, s, i),
          if (_note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _note,
              key: const Key('ruin-note'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 12),
          if (!r.slabDone)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in r.candidates)
                  LxButton.secondary(
                    key: Key('ruin-cand-$c'),
                    label: c,
                    expand: false,
                    onPressed: () => _place(c),
                  ),
              ],
            )
          else
            LxButton.primary(
              key: const Key('ruin-next'),
              label: r.index + 1 >= r.total ? '看结果' : '下一块石板',
              onPressed: () => setState(() {
                r.next();
                _note = '';
              }),
            ),
        ],
      ),
    );
  }

  Widget _line(RuinFixRound r, RuinSlab s, int i) {
    final isGap = s.gaps.contains(i);
    final filled = r.filled(i);
    final selected = r.selectedGap == i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        key: Key('ruin-line-$i'),
        onTap: isGap && filled == null
            ? () => setState(() => r.selectGap(i))
            : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: !isGap
                ? const Color(0xFFD7CCC8)
                : filled != null
                ? const Color(0xFFC8E6C9)
                : selected
                ? const Color(0xFFFFE082)
                : const Color(0xFFEEEEEE),
            borderRadius: BorderRadius.circular(8),
            border: isGap && filled == null
                ? Border.all(color: const Color(0xFF8D6E63), width: 2)
                : null,
          ),
          child: Text(
            isGap && filled == null
                ? '＿＿＿＿＿（缺了一句，点这里选）'
                : (filled ?? s.lines[i]),
          ),
        ),
      ),
    );
  }
}
