import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 短文判断界面组件（WBS 9.3，英语-41）。
///
/// 只负责展示与交互：短文（3–4 句）、问题（可选）与选项，选项只能选一次。
/// 判题交给 judgeJudgePassage。
class PassageCard extends StatefulWidget {
  const PassageCard({
    super.key,
    required this.passage,
    this.question,
    required this.options,
    required this.onChoose,
  });

  final String passage;
  final String? question;
  final List<String> options;
  final void Function(int index) onChoose;

  @override
  State<PassageCard> createState() => _PassageCardState();
}

class _PassageCardState extends State<PassageCard> {
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.passage, key: const Key('ps-passage')),
        if (widget.question != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(widget.question!, key: const Key('ps-question')),
          ),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoiceTile(
              key: Key('ps-option-$i'),
              subject: 'english',
              label: widget.options[i],
              state:
                  _chosen == i ? ChoiceState.selected : ChoiceState.normal,
              onTap: _chosen != null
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
