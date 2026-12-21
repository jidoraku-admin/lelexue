import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 句型转换界面组件（WBS 9.3，英语-40）。
///
/// 只负责展示与交互，判题交给 judgeTransformText / judgeTransformSequence。
/// 两种形态：
/// - 文本型（[tokens] 为 null）：显示原句与提示，学生输入答案后点提交；
/// - 排序型（[tokens] 非空）：学生依次点词块排句，可撤回，排完后点提交。
class TransformCard extends StatefulWidget {
  const TransformCard({
    super.key,
    required this.source,
    required this.hint,
    this.tokens,
    this.onSubmitText,
    this.onSubmitSequence,
  });

  final String source;
  final String hint;

  /// 排序型的词块，每项为 (id, 显示文字)。
  final List<(String, String)>? tokens;
  final void Function(String input)? onSubmitText;
  final void Function(List<String> chosen)? onSubmitSequence;

  @override
  State<TransformCard> createState() => _TransformCardState();
}

class _TransformCardState extends State<TransformCard> {
  final _controller = TextEditingController();
  final List<String> _chosen = [];
  bool _submitted = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.source, key: const Key('tf-source')),
        Text(widget.hint, key: const Key('tf-hint')),
        if (tokens == null) ..._textPart() else ..._sequencePart(tokens),
      ],
    );
  }

  List<Widget> _textPart() => [
    IgnorePointer(
      ignoring: _submitted,
      child: LxTextField(
        key: const Key('tf-input'),
        controller: _controller,
        hint: '输入答案',
        onChanged: (_) => setState(() {}),
      ),
    ),
    LxButton.primary(
      key: const Key('tf-submit'),
      label: '提交',
      expand: false,
      onPressed: _submitted || _controller.text.trim().isEmpty
          ? null
          : () {
              setState(() => _submitted = true);
              widget.onSubmitText?.call(_controller.text);
            },
    ),
  ];

  List<Widget> _sequencePart(List<(String, String)> tokens) {
    String label(String id) => tokens.firstWhere((t) => t.$1 == id).$2;
    return [
      Text(_chosen.map(label).join(' '), key: const Key('tf-answer')),
      Wrap(
        spacing: 8,
        children: [
          for (final t in tokens)
            LxButton.secondary(
              key: Key('tf-token-${t.$1}'),
              label: t.$2,
              expand: false,
              onPressed: _submitted || _chosen.contains(t.$1)
                  ? null
                  : () => setState(() => _chosen.add(t.$1)),
            ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LxButton.secondary(
            key: const Key('tf-undo'),
            label: '撤回',
            expand: false,
            onPressed: _submitted || _chosen.isEmpty
                ? null
                : () => setState(_chosen.removeLast),
          ),
          LxButton.primary(
            key: const Key('tf-submit'),
            label: '提交',
            expand: false,
            onPressed: _submitted || _chosen.length != tokens.length
                ? null
                : () {
                    setState(() => _submitted = true);
                    widget.onSubmitSequence?.call(List.of(_chosen));
                  },
          ),
        ],
      ),
    ];
  }
}
