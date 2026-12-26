import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 补全对话界面组件（WBS 9.3，英语-39）。
///
/// 只负责展示与交互：两句对话（[lineBefore]、[lineAfter]）中间缺一句，
/// 缺句处显示空位，学生选定后空位填入所选句子；选项只能选一次。
/// 判题交给 judgeCompleteDialogue。
class DialogueCard extends StatefulWidget {
  const DialogueCard({
    super.key,
    required this.lineBefore,
    required this.lineAfter,
    required this.options,
    required this.onChoose,
    this.isCorrect,
  });

  final String lineBefore;
  final String lineAfter;
  final List<String> options;
  final void Function(int index) onChoose;

  /// 给出时，选错不锁题，可改选别的答案；不给则选后即锁（旧行为）。
  final bool Function(int index)? isCorrect;

  @override
  State<DialogueCard> createState() => _DialogueCardState();
}

class _DialogueCardState extends State<DialogueCard> {
  int? _chosen;

  bool get _locked =>
      _chosen != null &&
      (widget.isCorrect == null || widget.isCorrect!(_chosen!));

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.lineBefore, key: const Key('dl-before')),
        Text(
          chosen == null ? '______' : widget.options[chosen],
          key: const Key('dl-blank'),
        ),
        Text(widget.lineAfter, key: const Key('dl-after')),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoiceTile(
              key: Key('dl-option-$i'),
              subject: 'english',
              label: widget.options[i],
              state: chosen == i ? ChoiceState.selected : ChoiceState.normal,
              onTap: _locked || chosen == i
                  ? null
                  : () {
                      setState(() => _chosen = i);
                      widget.onChoose(i);
                    },
            ),
          ),
      ],
    );
  }
}
