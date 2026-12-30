import 'package:material_ui/material_ui.dart';

import '../widgets/lx_ui.dart';
import 'feedback_models.dart';
import 'learning_location.dart';

/// 报告问题按钮：小号图标按钮，放在角落，不挡操作区与字卡。
/// 点开前调用 [onOpen]（视频页在此暂停），关闭后调用 [onClosed]（可继续）。
class FeedbackButton extends StatelessWidget {
  const FeedbackButton({
    super.key,
    required this.role,
    required this.client,
    required this.contextBuilder,
    this.templates = const FeedbackTemplatePack(),
    this.onOpen,
    this.onClosed,
  });

  final FeedbackRole role;
  final FeedbackClient client;

  /// 点开时取最新位置（秒数、状态、最近操作）。
  final FeedbackContext Function() contextBuilder;
  final FeedbackTemplatePack templates;
  final VoidCallback? onOpen;
  final VoidCallback? onClosed;

  Future<void> _open(BuildContext c) async {
    onOpen?.call();
    // 接入方没传单元、课时，从「当前学习位置」取（各科进入单元、进入课时各设一次）。
    final ctx = LearningLocation.fill(contextBuilder());
    await showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      builder: (_) => FeedbackSheet(
        role: role,
        client: client,
        context: ctx,
        templates: templates,
      ),
    );
    onClosed?.call();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    key: const Key('feedbackButton'),
    tooltip: '报告问题',
    iconSize: 20,
    icon: const Icon(Icons.flag_outlined, color: LxColors.textSecondary),
    onPressed: () => _open(context),
  );
}

/// 填空句表单：点选拼成一句话，不给空白输入框（0092 第 15 条）。
/// 老师版多一格教材页码，且没有「我不确定」。
class FeedbackSheet extends StatefulWidget {
  const FeedbackSheet({
    super.key,
    required this.role,
    required this.client,
    required this.context,
    this.templates = const FeedbackTemplatePack(),
  });

  final FeedbackRole role;
  final FeedbackClient client;
  final FeedbackContext context;
  final FeedbackTemplatePack templates;

  @override
  State<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<FeedbackSheet> {
  FeedbackType _type = FeedbackType.correction;
  String? _wrongTarget;
  FeedbackWrongKind? _wrongKind;
  String? _expected;
  String? _page;
  FeedbackRating? _rating;
  final Set<FeedbackReason> _reasons = {};
  bool _showExample = false;
  bool _sending = false;
  String? _notice;
  bool _done = false;

  bool get _teacher => widget.role == FeedbackRole.teacher;

  FeedbackSubmission _build() => FeedbackSubmission(
    role: widget.role,
    context: widget.context,
    type: _type,
    wrongTarget: _wrongTarget,
    wrongKind: _wrongKind,
    expected: _expected,
    textbookPage: _page,
    reasons: _reasons.toList(),
    rating: _rating,
  );

  Future<void> _submit() async {
    final s = _build();
    final miss = s.missing();
    if (miss.isNotEmpty) {
      setState(() => _notice = '还差：${miss.join('、')}');
      return;
    }
    setState(() {
      _sending = true;
      _notice = null;
    });
    FeedbackResult r;
    try {
      r = await widget.client.submit(s);
    } catch (_) {
      r = FeedbackResult.failed;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      switch (r) {
        case FeedbackResult.ok:
          _done = true;
          _notice = '谢谢你，已收到！';
        case FeedbackResult.rateLimited:
          _notice = '今天提交得够多啦，明天再来吧。';
        case FeedbackResult.evidenceMissing:
          _notice = '还差一点依据，请补全后再提交。';
        case FeedbackResult.piiSuspected:
          _notice = '内容里好像有电话或证件号，请去掉。';
        case FeedbackResult.queued:
          _done = true;
          _notice = '没发出去，已保存，会再试。';
        case FeedbackResult.failed:
          _notice = '没发出去，请稍后再试。';
      }
    });
  }

  Widget _chips<T>(
    List<T> values,
    String Function(T) label,
    bool Function(T) selected,
    void Function(T) onTap,
    String keyPrefix,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in values)
          ChoiceChip(
            key: Key('$keyPrefix:${label(v)}'),
            label: Text(label(v)),
            selected: selected(v),
            onSelected: (_) => setState(() => onTap(v)),
          ),
      ],
    );
  }

  static const _icons = <String, IconData>{
    '这里的＿＿错了': Icons.touch_app_outlined,
    '错在哪': Icons.help_outline,
    '应该是＿＿': Icons.check_circle_outline,
    '我觉得这一段＿＿': Icons.thumbs_up_down_outlined,
    '因为＿＿': Icons.lightbulb_outline,
  };

  /// 学生版短句前加图标（0092 第 15 条），老师版保持纯文字。
  Widget _section(String title, Widget body) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (!_teacher && _icons[title] != null) ...[
              Icon(
                _icons[title],
                key: Key('icon:$title'),
                size: 18,
                color: LxColors.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(title, style: const TextStyle(color: LxColors.textSecondary)),
          ],
        ),
        body,
      ],
    ),
  );

  List<Widget> _correction() {
    final ctx = widget.context;
    final targets = [...ctx.elements, ...widget.templates.commonErrors];
    final expectedOpts = <String>[
      ...ctx.answerCandidates,
      if (!_teacher) feedbackUnsure,
    ];
    return [
      _section(
        '这里的＿＿错了',
        _chips<FeedbackElement>(
          targets,
          (e) => e.label,
          (e) => _wrongTarget == e.id,
          (e) => _wrongTarget = e.id,
          'target',
        ),
      ),
      _section(
        '错在哪',
        _chips<FeedbackWrongKind>(
          FeedbackWrongKind.values,
          (k) => k.label,
          (k) => _wrongKind == k,
          (k) => _wrongKind = k,
          'kind',
        ),
      ),
      _section(
        '应该是＿＿',
        _chips<String>(
          expectedOpts,
          (e) => e == feedbackUnsure ? '我不确定' : e,
          (e) => _expected == e,
          (e) => _expected = e,
          'expected',
        ),
      ),
      if (_teacher)
        _section(
          '依据：教材第＿＿页',
          _chips<String>(
            const ['1-20', '21-40', '41-60', '61-80', '81-100', '100+'],
            (p) => p,
            (p) => _page == p,
            (p) => _page = p,
            'page',
          ),
        ),
    ];
  }

  List<Widget> _rate() => [
    _section(
      '我觉得这一段＿＿',
      _chips<FeedbackRating>(
        FeedbackRating.values,
        (r) => r.label,
        (r) => _rating == r,
        (r) => _rating = r,
        'rating',
      ),
    ),
    _section(
      '因为＿＿',
      _chips<FeedbackReason>(
        FeedbackReason.values,
        (r) => r.label,
        (r) => _reasons.contains(r),
        (r) => _reasons.contains(r) ? _reasons.remove(r) : _reasons.add(r),
        'reason',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '请不要写姓名和电话',
              key: Key('feedbackPrivacy'),
              style: TextStyle(color: LxColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ChoiceChip(
                  key: const Key('typeCorrection'),
                  label: const Text('有错'),
                  selected: _type == FeedbackType.correction,
                  onSelected: (_) =>
                      setState(() => _type = FeedbackType.correction),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  key: const Key('typeRating'),
                  label: const Text('评价'),
                  selected: _type == FeedbackType.rating,
                  onSelected: (_) =>
                      setState(() => _type = FeedbackType.rating),
                ),
                const Spacer(),
                TextButton(
                  key: const Key('feedbackExampleToggle'),
                  onPressed: () => setState(() => _showExample = !_showExample),
                  child: const Text('看例子'),
                ),
              ],
            ),
            if (_showExample)
              Container(
                key: const Key('feedbackExample'),
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(8),
                color: LxColors.outline,
                child: Text(
                  _type == FeedbackType.correction
                      ? widget.templates.correctionExample
                      : widget.templates.ratingExample,
                ),
              ),
            ..._type == FeedbackType.correction ? _correction() : _rate(),
            if (_notice != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_notice!, key: const Key('feedbackNotice')),
              ),
            const SizedBox(height: 8),
            if (_done)
              LxButton.secondary(
                label: '关闭',
                onPressed: () => Navigator.of(context).pop(),
              )
            else
              LxButton.primary(
                label: _sending ? '发送中…' : '提交',
                onPressed: _sending ? null : _submit,
              ),
          ],
        ),
      ),
    );
  }
}
