import 'package:flutter/services.dart' show SystemSound, SystemSoundType;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/fragment_words_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../back_to_learn.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';

/// C-IN-83 碎片拼词：上方列出目标，下方散着碎片，按顺序点碎片拼出，拼对划掉一个。
/// 不限时、不会输；拼错碎片放回并提示，不扣分；再点拼框里的碎片可退回。
/// 每个目标首次拼对或首次拼错各计一次作答（questionId 为目标 id）。
/// 过关页列出这一局学到的内容，点开看解释。
class FragmentWordsPage extends StatefulWidget {
  const FragmentWordsPage({
    super.key,
    required this.scoring,
    required this.level,
    this.onBackToLearn,
  });

  final ChemistryScoring scoring;
  final FragmentLevel level;

  /// 连续答错 2 次后「回到学习」的入口（C-IN-284）；不是从课内进来时为空。
  final VoidCallback? onBackToLearn;

  @override
  State<FragmentWordsPage> createState() => _FragmentWordsPageState();
}

class _FragmentWordsPageState extends State<FragmentWordsPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final List<String> _pool = widget.level.pool;
  final List<int> _picked = []; // 碎片池下标
  final Set<String> _done = {};
  final Set<String> _scored = {};
  final Set<String> _firstTry = {};
  String? _current;
  String? _note;
  final _wrongRun = WrongRun();

  FragmentTarget? get _target {
    for (final t in widget.level.targets) {
      if (_current == t.id && !_done.contains(t.id)) return t;
    }
    for (final t in widget.level.targets) {
      if (!_done.contains(t.id)) return t;
    }
    return null;
  }

  bool get _finished => _done.length == widget.level.targets.length;

  void _select(FragmentTarget t) => setState(() {
    _current = t.id;
    _picked.clear();
    _note = null;
  });

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// 手指引导：还没拼过任何碎片时，在第一个目标的首个碎片上亮发光圈。
  int? get _guideIndex {
    if (_done.isNotEmpty || _picked.isNotEmpty || _finished) return null;
    final t = _target;
    if (t == null) return null;
    for (var k = 0; k < _pool.length; k++) {
      if (_pool[k] == t.answer.first) return k;
    }
    return null;
  }

  void _tapPool(int i) {
    final t = _target;
    if (t == null || _picked.contains(i)) return;
    SystemSound.play(SystemSoundType.click);
    setState(() {
      _picked.add(i);
      final v = judgeFragments(t, [for (final k in _picked) _pool[k]]);
      if (v == FragmentVerdict.incomplete) return;
      _wrongRun.record(v == FragmentVerdict.correct);
      if (v == FragmentVerdict.correct) {
        if (_scored.add(t.id)) {
          _firstTry.add(t.id);
          _record(true, t.id);
        }
        _done.add(t.id);
        _note = null;
        _current = null;
      } else {
        if (_scored.add(t.id)) _record(false, t.id);
        SystemSound.play(SystemSoundType.alert);
        _note = '顺序或碎片不对，碎片已放回，再试一次。';
      }
      _picked.clear();
    });
  }

  void _undo(int slot) => setState(() => _picked.removeAt(slot));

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
    final cur = _target;
    final guide = _guideIndex;
    if (guide != null && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (guide == null && _pulse.isAnimating) {
      _pulse.stop();
    }
    if (_finished) {
      return LessonScaffold(
        subject: 'chemistry',
        title: lv.title,
        report: ChemReportButton(targetId: lv.title, questionId: lv.id),
        phase: 1,
        onClose: () => Navigator.of(context).maybePop(),
        body: ChemSettlement(
          firstTryCorrect: _firstTry.length,
          total: lv.targets.length,
          learned: [
            SettlementLearnedItem(title: '这一关拼词', explanation: lv.explain),
            for (final t in lv.targets)
              SettlementLearnedItem(title: t.text, explanation: t.learn),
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
            const Text(
              '点下面的碎片，按顺序拼出上面的化学式或名称，拼好一个划掉一个。',
              style: TextStyle(color: LxColors.text),
            ),
            const SizedBox(height: 8),
            Text(
              '已拼好 ${_done.length}/${lv.targets.length} 个',
              key: const Key('fw-progress'),
              style: const TextStyle(
                color: LxColors.text,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final t in lv.targets) _targetRow(t, cur),
            const SizedBox(height: 12),
            if (guide != null)
              const Text(
                '先点一个碎片试试',
                key: Key('fw-finger'),
                style: TextStyle(color: LxColors.brandAccent),
              ),
            if (cur != null) _slots(cur),
            const SizedBox(height: 12),
            _poolGrid(guide),
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _note!,
                  key: const Key('fw-note'),
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
            BackToLearnPrompt(run: _wrongRun, onTap: widget.onBackToLearn),
          ],
        ),
      ),
    );
  }

  Widget _targetRow(FragmentTarget t, FragmentTarget? cur) {
    final done = _done.contains(t.id);
    return InkWell(
      key: Key('fw-target-${t.id}'),
      onTap: done ? null : () => _select(t),
      child: Semantics(
        label: done ? '已拼好：${t.text}' : '目标：${t.prompt}',
        button: !done,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            done ? '${t.prompt}：${t.text}' : t.prompt,
            style: TextStyle(
              color: done ? LxColors.textSecondary : LxColors.text,
              decoration: done ? TextDecoration.lineThrough : null,
              fontWeight: cur?.id == t.id ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  /// 碎片池固定 3 列小块，不再一行 5 块或整宽竖条（C-IN-86）。
  Widget _poolGrid(int? guide) {
    const cols = 3;
    final items = [
      for (var i = 0; i < _pool.length; i++)
        if (!_picked.contains(i)) i,
    ];
    return Column(
      key: const Key('fw-pool'),
      children: [
        for (var r = 0; r < items.length; r += cols)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < cols; c++) ...[
                    if (c > 0) const SizedBox(width: 8),
                    Expanded(
                      child: r + c < items.length
                          ? _glow(
                              items[r + c],
                              items[r + c] == guide,
                              _fragment(items[r + c]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _glow(int i, bool on, Widget child) {
    if (!on) return child;
    return AnimatedBuilder(
      key: const Key('fw-glow'),
      animation: _pulse,
      builder: (_, c) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: LxColors.brandAccent.withValues(
                alpha: 0.35 + 0.4 * _pulse.value,
              ),
              blurRadius: 6 + 10 * _pulse.value,
              spreadRadius: 2 + 3 * _pulse.value,
            ),
          ],
        ),
        child: c,
      ),
      child: child,
    );
  }

  Widget _slots(FragmentTarget t) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (var s = 0; s < t.answer.length; s++)
        Semantics(
          // C-IN-200：槽位与碎片池里的同名碎片语义标签不同，读屏/自动化按字找不会点到槽位而撤销。
          label: s < _picked.length
              ? '第 ${s + 1} 格已放：${_pool[_picked[s]]}，点按撤回'
              : '第 ${s + 1} 格：空',
          button: s < _picked.length,
          excludeSemantics: true,
          child: InkWell(
            key: Key('fw-slot-$s'),
            onTap: s < _picked.length ? () => _undo(s) : null,
            child: Container(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: LxColors.textSecondary),
                borderRadius: BorderRadius.circular(6),
              ),
              child: _chemText(s < _picked.length ? _pool[_picked[s]] : '', 22),
            ),
          ),
        ),
    ],
  );

  Widget _fragment(int i) => Semantics(
    label: '碎片：${_pool[i]}',
    button: true,
    excludeSemantics: true,
    child: _fragmentBox(i),
  );

  Widget _fragmentBox(int i) => Material(
    color: LxColors.background,
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      key: Key('fw-frag-$i'),
      borderRadius: BorderRadius.circular(8),
      onTap: () => _tapPool(i),
      child: Container(
        // 不设 alignment：Container 带 alignment 会在 Wrap 里撑满整行，
        // 碎片变成整宽竖条（重玩 12-25 第二批）。
        constraints: const BoxConstraints(minHeight: 52),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: LxColors.textSecondary),
          borderRadius: BorderRadius.circular(8),
        ),
        child: _chemText(_pool[i], 24),
      ),
    ),
  );

  /// 下标数字 ₀-₉ 在网页版 CJK 字体里可能缺字显示空白（重玩 12-25），
  /// 改成小号数字下移，不依赖字体里的 Unicode 下标字符。
  static const _subs = '₀₁₂₃₄₅₆₇₈₉';

  Widget _chemText(String t, double size) {
    final base = TextStyle(
      color: LxColors.text,
      fontSize: size,
      fontWeight: FontWeight.bold,
    );
    final spans = <InlineSpan>[];
    for (final r in t.runes) {
      final ch = String.fromCharCode(r);
      final k = _subs.indexOf(ch);
      if (k < 0) {
        spans.add(TextSpan(text: ch));
      } else {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.translate(
              offset: Offset(0, size * 0.18),
              child: Text('$k', style: base.copyWith(fontSize: size * 0.65)),
            ),
          ),
        );
      }
    }
    return Text.rich(
      TextSpan(style: base, children: spans),
      textAlign: TextAlign.center,
    );
  }
}
