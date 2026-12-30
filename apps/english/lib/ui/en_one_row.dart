import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// 一句话的词块放同一行（重玩复验：「Point to your ear.」被拆成三个加一个）：
/// 放得下就排成一行；太宽先整体等比缩小（不小于 [minScale]）；
/// 缩到 [minScale] 还放不下，才像普通 Wrap 那样换行。
///
/// [labels] 是每块上的字，用 [style] 量宽：块宽 = max(字宽 + [chipPadding]，[minChipWidth])。
class EnOneRow extends StatelessWidget {
  const EnOneRow({
    super.key,
    required this.labels,
    required this.style,
    required this.chipPadding,
    required this.children,
    this.minChipWidth = 0,
    this.gap = 8,
    this.minScale = 0.7,
  }) : assert(labels.length == children.length);

  final List<String> labels;
  final TextStyle style;
  final double chipPadding;
  final double minChipWidth;
  final double gap;
  final double minScale;
  final List<Widget> children;

  Widget _row({required MainAxisSize size}) => Row(
    mainAxisSize: size,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        children[i],
      ],
    ],
  );

  Widget _wrap() => Wrap(
    alignment: WrapAlignment.center,
    spacing: gap,
    runSpacing: gap,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    if (children.length < 2) return _wrap();
    return LayoutBuilder(
      builder: (context, box) {
        var natural = gap * (labels.length - 1);
        for (final t in labels) {
          final tp = TextPainter(
            text: TextSpan(
              text: t,
              style: style.copyWith(fontFamily: LxTheme.fontFamily),
            ),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final w = tp.width + chipPadding;
          natural += w < minChipWidth ? minChipWidth : w;
        }
        final maxW = box.maxWidth;
        if (!maxW.isFinite || natural <= maxW) {
          return _row(size: MainAxisSize.max);
        }
        if (maxW / natural >= minScale) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: _row(size: MainAxisSize.min),
          );
        }
        return _wrap();
      },
    );
  }
}
