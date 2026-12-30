// 「学」页每屏配图的共用件：渐变底面板、滑块、说明字。
// 各单元的图各建独立文件（figures_u1_3.dart / figures_u4_7.dart），只在 figure_registry.dart 登记。
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

/// 每屏配图的构造函数。
typedef ScreenFigureBuilder = Widget Function(BuildContext context);

/// 画面的统一尺寸比（宽:高）。手机上占满宽，宽屏上限高 340。
const double kFigureRatio = 1.6;

/// 渐变底面板：图的统一外框（与课页示意图屏同一渐变）。
class FigurePanel extends StatelessWidget {
  const FigurePanel({
    super.key,
    required this.child,
    this.caption,
    this.ratio = kFigureRatio,
  });

  final Widget child;

  /// 图下面的一行说明（示意图、单位等）；由程序写字。
  final String? caption;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: AspectRatio(
              aspectRatio: ratio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFD9F2E3), Color(0xFFB9E4CF)],
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
          if (caption != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                caption!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: LxTheme.fontFamily,
                  fontSize: 13,
                  color: Color(0xFF5B6B7F),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 带标题和当前值的滑块（可拖动演示用）。
class FigureSlider extends StatelessWidget {
  const FigureSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.display,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  /// 右侧显示的值（如“60 ℃”）；缺省不显示。
  final String? display;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontFamily: LxTheme.fontFamily, fontSize: 13),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        if (display != null)
          SizedBox(
            width: 56,
            child: Text(
              display!,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: LxTheme.fontFamily,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}
