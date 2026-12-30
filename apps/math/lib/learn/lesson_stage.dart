// 数学课页「学」第一屏的情境舞台：图来自共用 SceneAssets（按单元、课取图），
// 算式与价签用 Text 按比例叠在图上（不烤进图里）；没有图的课返回 null，页面退回主题色 + 角色。
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/scene_assets.dart';

/// 从 lessonId（如 `math.g3.v1.u02.l01`）取出（单元序号, 课序号）；取不出返回 null。
(int, int)? parseLessonId(String lessonId) {
  final m = RegExp(r'\.u(\d+)\.l(\d+)$').firstMatch(lessonId);
  if (m == null) return null;
  return (int.parse(m.group(1)!), int.parse(m.group(2)!));
}

/// 叠在舞台图上的一段文字：[cx]、[cy] 为中心点占图宽高的比例，[w] 为宽占图宽比例，[size] 为按 960 宽设计的字号。
class StageLabel {
  const StageLabel(this.text, this.cx, this.cy, this.w, this.size, this.kind);
  final String text;
  final double cx;
  final double cy;
  final double w;
  final double size;
  final StageLabelKind kind;
}

enum StageLabelKind { board, tag, plain }

/// 舞台图的设计宽高（像素，叠字坐标按它换算比例）。
const double kStageW = 960;
const double kStageH = 400;

/// 第 2 单元第 1 课：文具店，存钱罐故事（存钱罐 36 元 → 买本子花 12 元 → 卖旧书得 8 元）。
/// 图里没有黑板，在墙面空白处挂一块小黑板写算式；价签各飘在自己的物件正上方：
/// 存钱罐（图宽 0.67）36 元、柜台上的本子（0.52）12 元、右边书堆（0.86）8 元。
/// 书堆左边那张空白价签不写字；各块之间留出间距，窄屏字号有下限时也不互相压住。
const Map<(int, int), List<StageLabel>> kStageLabels = {
  (2, 1): [
    StageLabel('36 − 12 + 8', 0.50, 0.36, 0.26, 36, StageLabelKind.board),
    StageLabel('36 元', 0.70, 0.44, 0.105, 28, StageLabelKind.tag),
    StageLabel('12 元', 0.52, 0.64, 0.105, 28, StageLabelKind.tag),
    StageLabel('8 元', 0.865, 0.57, 0.09, 28, StageLabelKind.tag),
  ],
};

/// 舞台图 + 叠字；该课没有登记舞台图时返回 null。
Widget? mathLessonStage(int unitNo, int lessonNo) {
  final img = SceneAssets.lesson('math', unitNo, lessonNo, fit: BoxFit.fill);
  if (img == null) return null;
  final labels = kStageLabels[(unitNo, lessonNo)] ?? const <StageLabel>[];
  return MathLessonStageArt(image: img, labels: labels);
}

class MathLessonStageArt extends StatelessWidget {
  const MathLessonStageArt({
    super.key,
    required this.image,
    this.labels = const [],
  });

  final Widget image;
  final List<StageLabel> labels;

  @override
  Widget build(BuildContext context) {
    // 舞台按「可用宽、可用高」里放得下的最大等比尺寸画：父级给了有限高度（课页同屏不滚动）
    // 就按高度缩小并居中；没限高时按宽度铺满。
    return LayoutBuilder(
      builder: (context, box) {
        const ratio = kStageW / kStageH;
        final maxH = box.hasBoundedHeight ? box.maxHeight : double.infinity;
        final sw = math.min(box.maxWidth, maxH * ratio);
        return Align(
          child: SizedBox(
            key: const Key('math-stage-box'),
            width: sw,
            height: sw / ratio,
            child: _art(),
          ),
        );
      },
    );
  }

  Widget _art() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: kStageW / kStageH,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            final k = w / kStageW;
            return Stack(
              children: [
                Positioned.fill(child: ExcludeSemantics(child: image)),
                for (final l in labels)
                  Positioned(
                    left: l.cx * w,
                    top: l.cy * h,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      // 价签随字宽收紧（窄屏字号有下限，不被图宽压到看不清）；算式板按图宽比例。
                      child: l.kind == StageLabelKind.board
                          ? SizedBox(width: l.w * w, child: _label(l, k))
                          : _label(l, k),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _label(StageLabel l, double k) {
    final text = Text(
      l.text,
      key: Key('stage-label-${l.text}'),
      textAlign: TextAlign.center,
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: l.kind == StageLabelKind.board
            ? l.size * k
            : (l.size * k < (l.kind == StageLabelKind.tag ? 11 : 9)
                  ? (l.kind == StageLabelKind.tag ? 11 : 9)
                  : l.size * k),
        height: 1.1,
        fontWeight: FontWeight.w800,
        color: switch (l.kind) {
          StageLabelKind.board => const Color(0xFFFFFFFF),
          _ => const Color(0xFF5A3A1E),
        },
      ),
    );
    switch (l.kind) {
      case StageLabelKind.board:
        return AspectRatio(
          aspectRatio: 307 / 80,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF2F5D4B),
              borderRadius: BorderRadius.circular(8 * k),
              border: Border.all(color: const Color(0xFFB07A45), width: 5 * k),
            ),
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: text),
            ),
          ),
        );
      case StageLabelKind.tag:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF6),
            borderRadius: BorderRadius.circular(6 * k),
            border: Border.all(color: const Color(0xFFD9A066), width: 2 * k),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: 3 * k + 1,
              horizontal: 6 * k + 2,
            ),
            child: text,
          ),
        );
      case StageLabelKind.plain:
        return text;
    }
  }
}
