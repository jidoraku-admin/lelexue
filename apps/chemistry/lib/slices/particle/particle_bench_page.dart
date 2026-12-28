import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../content/particle_bench_model.dart';
import '../../scoring/chemistry_scoring.dart';
import '../chem_settlement.dart';
import '../report_entry.dart';
import 'atom_view.dart';
import 'electrolysis_play.dart';
import 'particle_table.dart';

/// C-R8 粒子/配平台：往台面加减粒子，搭出目标或配平，点「检查」看哪条规则没满足。
/// 首次检查计一次作答；之后重试只给提示，不扣分。
/// 专用理由：共通暂无粒子计数台模板，本页为化学适配层，可上移。
class ParticleBenchPage extends StatefulWidget {
  const ParticleBenchPage({
    super.key,
    required this.scoring,
    required this.task,
    this.runLabel,
    this.onTaskDone,
  });

  final ChemistryScoring scoring;
  final ParticleTask task;

  /// 连续出题时的进度文字（如「第 2 / 4 题」）；单题入口为空。
  final String? runLabel;

  /// 连续出题时：本题做对后点「下一题」回调（参数为是否第一次检查就对）；
  /// 为空则本页自己走结算页（单题入口）。
  final void Function(bool firstTryCorrect)? onTaskDone;

  @override
  State<ParticleBenchPage> createState() => _ParticleBenchPageState();
}

class _ParticleBenchPageState extends State<ParticleBenchPage> {
  late bool _safetyRead = widget.task.safety.trim().isEmpty;
  late final BenchState _state = {
    for (final p in widget.task.particles) p.id: 0,
  };
  bool _scored = false;
  bool _done = false;
  bool _firstOk = false;
  int _elOk = 0; // 水通电：送对的次数
  int _elTotal = 0; // 水通电：送对加送错的次数，用来给结算页算星
  List<ParticleRule> _failed = const [];

  void _add(String id, int d) {
    if (_done) return;
    setState(() {
      final v = (_state[id] ?? 0) + d;
      _state[id] = v < 0
          ? 0
          : (v > (widget.task.mode == 'atom' ? 20 : 12)
                ? (widget.task.mode == 'atom' ? 20 : 12)
                : v);
    });
  }

  /// 水通电的操作玩法做完：全程没送错管才算第一次就对，计一次作答。
  void _electrolysisSolved(bool noMistake, int okSends, int mistakes) {
    final t = widget.task;
    _elOk = okSends;
    _elTotal = okSends + mistakes;
    if (!_scored) {
      _scored = true;
      _firstOk = noMistake;
      widget.scoring.recordAnswer(
        knowledgePointId: t.knowledgePointId,
        level: 1,
        correct: noMistake,
        answeredAt: DateTime.now().toUtc(),
        questionId: t.id,
      );
    }
    setState(() => _done = true);
  }

  void _check() {
    final t = widget.task;
    final r = judgeParticle(t, _state);
    if (!_scored) {
      _scored = true;
      _firstOk = r.ok;
      widget.scoring.recordAnswer(
        knowledgePointId: t.knowledgePointId,
        level: 1,
        correct: r.ok,
        answeredAt: DateTime.now().toUtc(),
        questionId: t.id,
      );
    }
    setState(() {
      _failed = r.failedRules;
      _done = r.ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    if (_done && widget.onTaskDone != null) {
      return LessonScaffold(
        subject: 'chemistry',
        title: t.title,
        report: ChemReportButton(targetId: t.title),
        onClose: () => Navigator.of(context).maybePop(),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.runLabel != null) Text(widget.runLabel!),
              const SizedBox(height: 12),
              Text(
                _firstOk ? '搭对了！' : '调整后搭对了。',
                key: const Key('particle-run-ok'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: LxColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(t.explain, style: const TextStyle(color: LxColors.text)),
              const SizedBox(height: 16),
              LxButton.primary(
                key: const Key('particle-run-next'),
                onPressed: () => widget.onTaskDone!(_firstOk),
                label: '下一题',
              ),
            ],
          ),
        ),
      );
    }
    if (_done) {
      return LessonScaffold(
        subject: 'chemistry',
        title: t.title,
        report: ChemReportButton(targetId: t.title),
        onClose: () => Navigator.of(context).maybePop(),
        body: Column(
          children: [
            Container(
              key: const Key('particle-correct'),
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LxColors.brandAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _firstOk
                    ? '✓ 搭对了！${t.explain}'
                    : '✓ 调整之后搭对了，这一局不记一次答对。${t.explain}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: LxColors.text,
                ),
              ),
            ),
            Expanded(
              child: ChemSettlement(
                firstTryCorrect: _elTotal > 0 ? _elOk : (_firstOk ? 1 : 0),
                total: _elTotal > 0 ? _elTotal : 1,
                learned: [
                  SettlementLearnedItem(title: t.title, explanation: t.explain),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return LessonScaffold(
      subject: 'chemistry',
      title: t.title,
      report: ChemReportButton(targetId: t.title),
      onClose: () => Navigator.of(context).maybePop(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: !_safetyRead
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '安全提示：${t.safety}',
                    key: const Key('safety-gate'),
                    style: const TextStyle(color: LxColors.text),
                  ),
                  const SizedBox(height: 16),
                  LxButton.primary(
                    onPressed: () => setState(() => _safetyRead = true),
                    label: '我读完了',
                  ),
                ],
              )
            : _content(t),
      ),
    );
  }

  /// 比例类规则按台面情况区分错在哪（缺一种、某一种偏少、偏多）；其余规则用数据里的提示。
  String _hintFor(ParticleTask t, ParticleRule r) {
    if (r.type == 'balanced') return _balancedHint(t, r);
    if (r.type != 'ratio') return r.hint;
    final a = t.particles.firstWhere((p) => p.id == r.args['a']);
    final b = t.particles.firstWhere((p) => p.id == r.args['b']);
    String short(String l) => l.split(RegExp(r'[（(]')).first.trim();
    final na = _state[a.id] ?? 0;
    final nb = _state[b.id] ?? 0;
    if (na == 0 || nb == 0) {
      return '还缺一种：台面上要同时有「${short(a.label)}」和「${short(b.label)}」。';
    }
    final ra = r.args['ra']! as int;
    final rb = r.args['rb']! as int;
    if (na * rb < nb * ra) {
      return '「${short(a.label)}」相对「${short(b.label)}」放少了，再调一调。';
    }
    return '「${short(a.label)}」相对「${short(b.label)}」放多了，再调一调。';
  }

  /// 配平类规则：指出具体哪种原子左右不相等（只说个数，不说答案）。
  String _balancedHint(ParticleTask t, ParticleRule r) {
    final left = (r.args['left']! as List).cast<String>();
    final right = (r.args['right']! as List).cast<String>();
    final byId = {for (final p in t.particles) p.id: p};
    int n(String id) => _state[id] ?? 0;
    if ([...left, ...right].any((id) => n(id) <= 0)) {
      return '每种物质至少要放 1 个，再数一数。';
    }
    Map<String, int> total(List<String> side) {
      final m = <String, int>{};
      for (final id in side) {
        byId[id]!.atoms.forEach((e, c) => m[e] = (m[e] ?? 0) + c * n(id));
      }
      return m;
    }

    final l = total(left);
    final rr = total(right);
    for (final e in l.keys) {
      if (l[e] != rr[e]) {
        return '$e 原子：左边 ${l[e]} 个，右边 ${rr[e] ?? 0} 个，还不相等，调一调系数。';
      }
    }
    return '左右两边原子数已经相等了，但系数还能约成更简单的整数比。';
  }

  Widget _content(ParticleTask t) {
    if (t.mode == 'electrolysis') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.runLabel != null) ...[
            Text(widget.runLabel!, key: const Key('particle-run-label')),
            const SizedBox(height: 8),
          ],
          ElectrolysisPlay(onSolved: _electrolysisSolved),
          const SizedBox(height: 12),
          const Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.runLabel != null) ...[
          Text(widget.runLabel!, key: const Key('particle-run-label')),
          const SizedBox(height: 8),
        ],
        const Text(
          '点＋／－往台面放粒子，数一数，搭好后点「检查」；第一次检查就对才算一次答对，错了可以调整后再检查。',
          style: TextStyle(fontSize: 18, color: LxColors.text),
        ),
        const SizedBox(height: 8),
        if (t.mode == 'atom') ...[
          // 题干完整写出目标（原子或离子），避免顶部标题被截断后看不到要搭什么。
          Text(
            '目标：${t.title.replaceFirst(RegExp('^搭(原子|离子)：'), '')}',
            key: const Key('particle-atom-goal'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const SizedBox(height: 8),
          AtomView(state: _state),
        ],
        ParticleTable(particles: t.particles, state: _state),
        const SizedBox(height: 8),
        for (final p in t.particles)
          Row(
            children: [
              Expanded(
                child: Text(
                  p.label,
                  style: const TextStyle(color: LxColors.text),
                ),
              ),
              IconButton(
                key: Key('particle-minus-${p.id}'),
                tooltip: '减少',
                icon: const Icon(Icons.remove),
                onPressed: () => _add(p.id, -1),
              ),
              Text(
                '${_state[p.id]}',
                key: Key('particle-count-${p.id}'),
                style: const TextStyle(fontSize: 20, color: LxColors.text),
              ),
              IconButton(
                key: Key('particle-plus-${p.id}'),
                tooltip: '增加',
                icon: const Icon(Icons.add),
                onPressed: () => _add(p.id, 1),
              ),
              if (t.mode == 'atom')
                TextButton(
                  key: Key('particle-plus5-${p.id}'),
                  onPressed: () => _add(p.id, 5),
                  child: const Text('＋5'),
                ),
            ],
          ),
        const SizedBox(height: 8),
        LxButton.primary(onPressed: _done ? null : _check, label: '检查'),
        for (final r in _failed)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _hintFor(t, r),
              key: const Key('particle-hint'),
              style: const TextStyle(color: LxColors.text),
            ),
          ),
        if (_done) ...[
          const SizedBox(height: 8),
          Text(
            t.explain,
            key: const Key('particle-done'),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: LxColors.text,
            ),
          ),
          const RestHintBar(message: '这一组完成了，休息一下再继续吧，进度已保存。'),
        ],
        const SizedBox(height: 12),
        const Text('仅作教材实验示意，不在家操作', style: TextStyle(color: LxColors.text)),
      ],
    );
  }
}
