import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 选择题界面组件（WBS 9.3，英语-38）。
///
/// 只负责展示与交互：题干文字（可选）与选项，选项只能选一次。
/// 选项用共通 v2 ChoiceTile（EN-T-286）。
/// 判题交给 judgeChoose；看图题的图片由上层通过 [stemWidget] 传入。
class ChooseCard extends StatefulWidget {
  const ChooseCard({
    super.key,
    this.stemText,
    this.stemWidget,
    required this.options,
    required this.onChoose,
    this.isCorrect,
  });

  /// 给出时：选错不锁题，可改选其他项（EN-T-490 ③）；选对才锁定。
  final bool Function(int index)? isCorrect;

  final String? stemText;
  final Widget? stemWidget;
  final List<String> options;
  final void Function(int index) onChoose;

  @override
  State<ChooseCard> createState() => _ChooseCardState();
}

class _ChooseCardState extends State<ChooseCard> {
  int? _chosen;

  bool get _locked =>
      _chosen != null &&
      (widget.isCorrect == null || widget.isCorrect!(_chosen!));

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.stemWidget != null) widget.stemWidget!,
        if (widget.stemText != null)
          Text(
            widget.stemText!,
            key: const Key('ch-stem'),
            style: TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 20),
          ),
        for (var i = 0; i < widget.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoiceTile(
              key: Key('ch-option-$i'),
              subject: 'english',
              label: widget.options[i],
              state: _chosen == i ? ChoiceState.selected : ChoiceState.normal,
              onTap: _locked || _chosen == i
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
