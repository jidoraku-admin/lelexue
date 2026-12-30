import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/chemistry_assets.dart';
import '../../content/chemistry_edition.dart';
import '../../content/triple_match_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../chem_svg.dart';
import '../report_entry.dart';

/// C-IN-82 三合一消除：点三张卡，名称、符号、图同组才消。
/// 不限时、不会输；选错三张轻轻弹回并说明原因，不扣分；再点已选的卡可放回。
/// 每组首次凑齐或首次凑错各计一次作答（questionId 为组 id），重试不重复计。
class TripleMatchPage extends StatefulWidget {
  const TripleMatchPage({
    super.key,
    required this.scoring,
    required this.level,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final TripleLevel level;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  @override
  State<TripleMatchPage> createState() => _TripleMatchPageState();
}

class _TripleMatchPageState extends State<TripleMatchPage> {
  final List<String> _picked = [];
  final Set<String> _cleared = {}; // 已消的组
  final Set<String> _scored = {};
  final Set<String> _missed = {}; // 凑错过的组（不算首次正确）
  String? _note;
  final _wrongRun = WrongRun();
  String? _reason;
  late final List<TripleCard> _cards;

  @override
  void initState() {
    super.initState();
    // 交错排列：同组的三张不相邻（按 名称/符号/图 三段轮转）。
    final all = widget.level.cards;
    final n = widget.level.groups.length;
    _cards = [
      for (var k = 0; k < 3; k++)
        for (var g = 0; g < n; g++) all[((g + k) % n) * 3 + k],
    ];
  }

  bool get _done => _cleared.length == widget.level.groups.length;

  void _tap(TripleCard c) {
    if (_cleared.contains(c.groupId)) return;
    setState(() {
      if (_picked.contains(c.id)) {
        _picked.remove(c.id);
        return;
      }
      if (_picked.length >= 3) return;
      _picked.add(c.id);
      if (_picked.length < 3) return;
      final cards = [
        for (final x in _cards)
          if (_picked.contains(x.id)) x,
      ];
      final r = judgeTriple(widget.level, cards);
      final gid = cards.first.groupId;
      _wrongRun.record(r.cleared);
      if (r.cleared) {
        if (_scored.add(gid)) _record(true, gid);
        _cleared.add(gid);
        _reason = r.group!.reason;
        _note = null;
      } else {
        if (cards.every((x) => x.groupId == gid) == false) {
          // 凑错：每个涉及的组首次出错记一次。
          final key =
              'w-${cards.map((x) => x.groupId).toSet().toList()..sort()}';
          if (_scored.add(key)) _record(false, cards.first.groupId);
        }
        // 一次凑错只记一组（与记分同一组）：以前三张各算一组，三组的关错一次就 0 星。
        _missed.add(cards.first.groupId);
        _note = r.wrongNote;
        _reason = null;
      }
      _picked.clear();
    });
  }

  /// 记分出错不能让页面卡在 setState 里冻结（C-IN-207：3★ 漏传 newContext 曾致冻结），
  /// 记分失败只丢这一条记录，学生继续玩。
  void _record(bool ok, String qid) {
    try {
      widget.scoring.recordAnswer(
        knowledgePointId: widget.level.knowledgePointId,
        level: widget.level.level,
        newContext: widget.level.level == 3,
        correct: ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: qid,
      );
    } on Object catch (e) {
      debugPrint('记分失败，已跳过：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    final total = lv.groups.length;
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: lv.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: total - _missed.length,
          total: total,
          learned: [
            SettlementLearnedItem(title: '这一关消除', explanation: lv.explain),
            for (final g in lv.groups)
              SettlementLearnedItem(
                title: '${g.name} ${g.symbol}',
                explanation: g.reason,
              ),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: lv.title,
      report: ChemReportButton(targetId: lv.title, questionId: lv.id),
      phase: 1,
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              lv.title.contains('元素')
                  ? '点三张：元素名称、符号、图是同一种元素，就能消掉。'
                  : '点三张：物质名称、化学式、图是同一种物质，就能消掉。',
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            Text(
              '已消 ${_cleared.length}/$total 组',
              key: const Key('tm-progress'),
              style: const TextStyle(
                color: LxColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_cleared.isEmpty && _picked.isEmpty)
              const Text(
                '先点一张卡试试',
                key: Key('tm-finger'),
                style: TextStyle(color: LxColors.brandAccent),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _cards)
                  if (!_cleared.contains(c.groupId)) _card(c),
              ],
            ),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _note!,
                  key: const Key('tm-note'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            BackToLearnPrompt(run: _wrongRun, onTap: widget.onBackToLearn),
            if (_reason != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '✓ $_reason',
                  key: const Key('tm-reason'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(TripleCard c) {
    final sel = _picked.contains(c.id);
    final big = c.kind != TripleKind.name;
    return Material(
      color: sel ? LxColors.brandAccent : LxColors.background,
      borderRadius: BorderRadius.circular(8),
      child: Semantics(
        // C-IN-200：同组三张卡的读屏/自动化标签带类型前缀且互不相同，选中状态可读，
        // 按字找卡不会点到另一张而把已选的取消。
        label: switch (c.kind) {
          TripleKind.name => '名称：${c.label}',
          TripleKind.symbol => '符号：${c.label}',
          TripleKind.picture => '图：${c.alt.isEmpty ? c.label : c.alt}',
        },
        button: true,
        selected: sel,
        excludeSemantics: true,
        child: InkWell(
          key: Key('tm-card-${c.id}'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => _tap(c),
          child: Container(
            constraints: const BoxConstraints(minWidth: 72, minHeight: 56),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border.all(color: LxColors.textSecondary),
              borderRadius: BorderRadius.circular(8),
            ),
            child: c.kind == TripleKind.picture
                ? DefaultAssetBundle(
                    // hub 里资源在包路径下，须用化学资源包读取。
                    bundle: chemistryBundle,
                    child: ChemSvg(
                      chemistryAssetPath('images/triple/${c.groupId}.svg'),
                      size: 44,
                    ),
                  )
                : Text(
                    c.label,
                    style: TextStyle(
                      color: LxColors.text,
                      fontSize: big ? 28 : 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
