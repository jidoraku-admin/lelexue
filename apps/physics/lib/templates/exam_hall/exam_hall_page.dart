// R11 书院考场（PH-IN-39，依 round2/briefs/r11-exam-hall.md）。
// 章 Boss 换主题壳：答对「出招」，答错看解释；失败不扣任何东西，结果页按知识点指回去温习。
// 无计时、无排名、无对战。六章共用本页，章差异只在 exam_hall.json 与题库。原创主题壳。
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../../core/physics_assets.dart';
import '../template_common.dart';
import 'exam_logic.dart';

ExamData parseExamData(String source) {
  final root = jsonDecode(source);
  final texts = parseTexts(root, examTextKeys, 'exam_hall');
  final list = root is Map ? root['chapters'] : null;
  if (list is! List || list.isEmpty) {
    throw const FormatException('exam_hall：缺少 chapters');
  }
  return ExamData(
    texts: texts,
    chapters: [
      for (final c in list)
        ExamChapter(
          chapter: (c as Map)['chapter'] as int,
          examiner: c['examiner'] as String,
          realmName: c['realmName'] as String,
          bossBank: c['bossBank'] as String,
          reviewBank: c['reviewBank'] as String,
          hp: c['hp'] as int,
          passDamage: c['passDamage'] as int,
        ),
    ],
  );
}

enum _Phase { exam, result }

class ExamHallPage extends StatefulWidget {
  const ExamHallPage({
    super.key,
    required this.chapter,
    required this.onPassed,
    this.source,
    this.bankSource,
    this.onReview,
  });

  final int chapter;
  final VoidCallback onPassed;

  /// 测试可注入 exam_hall.json 与题库文本；为空则读取资源文件。
  final String? source;
  final String? bankSource;

  /// 点「去温习」时回调知识点 id，由入口带回对应游戏。
  final void Function(String pointId)? onReview;

  @override
  State<ExamHallPage> createState() => _ExamHallPageState();
}

class _ExamHallPageState extends State<ExamHallPage> {
  ExamData? _data;
  ExamChapter? _ch;
  List<ExamQuestion> _qs = const [];
  Object? _error;
  List<bool> _answers = [];
  int? _chosen;
  _Phase _phase = _Phase.exam;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final src =
            widget.source ??
            await loadPhysicsString(physicsData('exam_hall.json'));
        final data = parseExamData(src);
        final ch = data.chapter(widget.chapter);
        final bank =
            widget.bankSource ??
            await loadPhysicsString(physicsData(ch.bossBank));
        final qs = parseExamQuestions(jsonDecode(bank), ch.hp);
        if (mounted) {
          setState(() {
            _data = data;
            _ch = ch;
            _qs = qs;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _error = e);
      }
    }();
  }

  String _t(String k, [Map<String, Object> a = const {}]) => _data!.text(k, a);

  void _choose(int i) {
    if (_chosen != null) return;
    setState(() {
      _chosen = i;
      _answers = [..._answers, _qs[_answers.length].judge(i)];
    });
  }

  void _next() {
    if (_answers.length >= _qs.length) {
      final r = judgeExam(_answers, passDamage: _ch!.passDamage);
      setState(() => _phase = _Phase.result);
      if (r.passed && !_reported) {
        _reported = true;
        widget.onPassed();
      }
    } else {
      setState(() => _chosen = null);
    }
  }

  void _retry() => setState(() {
    _answers = [];
    _chosen = null;
    _phase = _Phase.exam;
  });

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return LessonScaffold(
      subject: 'physics',
      title: data == null ? '' : _t('title', {'realm': _ch!.realmName}),
      phase: 2,
      onClose: () => Navigator.of(context).maybePop(),
      body: data == null
          ? Center(
              child: _error != null
                  ? const Text('考场暂时打不开，请稍后再试。', key: Key('exam-error'))
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_phase == _Phase.exam) ..._examView() else ..._resultView(),
              ],
            ),
    );
  }

  List<Widget> _examView() {
    final idx = _chosen == null ? _answers.length : _answers.length - 1;
    final q = _qs[idx];
    final hits = _answers.where((a) => a).length;
    return [
      Text(
        _t('progress', {'n': idx + 1, 'total': _qs.length}),
        key: const Key('exam-progress'),
      ),
      Text(
        '${_ch!.examiner}：$hits / ${_ch!.passDamage}',
        key: const Key('exam-hits'),
      ),
      const SizedBox(height: 12),
      Text(q.prompt, key: const Key('exam-prompt')),
      const SizedBox(height: 12),
      for (var i = 0; i < q.options.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: LxButton.secondary(
            key: Key('exam-option-$i'),
            label: q.options[i],
            onPressed: _chosen == null ? () => _choose(i) : null,
          ),
        ),
      if (_chosen != null) ...[
        Text(
          _answers.last
              ? _t('hit', {'examiner': _ch!.examiner})
              : _t('miss', {'explanation': q.explanation}),
          key: const Key('exam-feedback'),
        ),
        const SizedBox(height: 8),
        LxButton.primary(
          key: const Key('exam-next'),
          label: _answers.length >= _qs.length ? _t('result') : _t('next'),
          onPressed: _next,
        ),
      ],
    ];
  }

  List<Widget> _resultView() {
    final r = judgeExam(_answers, passDamage: _ch!.passDamage);
    final weak = weakPoints(_qs, _answers);
    final args = {'hits': r.hits, 'total': r.total, 'pass': r.passDamage};
    return [
      Text(
        r.passed ? _t('passed', args) : _t('retry', args),
        key: const Key('exam-result'),
      ),
      if (weak.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(_t('weakTitle')),
        for (final p in weak)
          Row(
            children: [
              Expanded(child: Text(_t('weakItem', {'n': pointOrdinal(p)}))),
              LxButton.secondary(
                key: Key('exam-weak-$p'),
                label: _t('review'),
                expand: false,
                onPressed: () => widget.onReview?.call(p),
              ),
            ],
          ),
      ],
      const SizedBox(height: 12),
      if (!r.passed)
        LxButton.primary(
          key: const Key('exam-retry'),
          label: _t('retry', args),
          onPressed: _retry,
        )
      else
        LxButton.primary(
          key: const Key('exam-close'),
          label: _t('close'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
    ];
  }
}
