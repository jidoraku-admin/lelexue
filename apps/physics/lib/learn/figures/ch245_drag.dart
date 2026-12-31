// 第 2、4、5 章「动手试」：拖滑块，图和读数一起变（入射角→反射角/折射角，物距→像，频率/振幅→波形，物距→镜中像）。
// 与静态图用同一套画图函数（fig_ch02/04/05.dart），数值由 fig_geom.dart 算出；滑块、读数用 ch01_fig_kit.dart 的共用零件。
import 'package:material_ui/material_ui.dart';

import 'ch01_fig_kit.dart';
import 'fig_ch02.dart';
import 'fig_ch04.dart';
import 'fig_ch05.dart';
import 'fig_core.dart';
import 'fig_geom.dart';

// ───────── 读数文字（纯函数，测试用） ─────────

double dragAngle(double p) => 10 + (p * 14).round() * 5.0; // 10°…80°，每 5°
String reflectionReadout(double a) =>
    '入射角 ${a.round()}°，反射角 ${reflectionAngle(a).round()}°：反射角等于入射角。';
String refractionReadout(double a) {
  final r = refractAngle(a, kNAir, kNWater)!;
  return '入射角 ${a.round()}°，折射角约 ${r.round()}°：光从空气斜射入水，折射角小于入射角（水的折射率取 1.33）。';
}

double dragMirrorU(double p) => 30 + (p * 16).round() * 5.0; // 30…110（图上单位）
String mirrorReadout(double u) =>
    '物到镜面 ${figNum(u / 10, 1)} 格，像到镜面 ${figNum(mirrorImageX(-u) / 10, 1)} 格：像和物到镜面一样远。';

const double kDragFocal = 10;
double dragLensU(double p) => 5 + (p * 40).round().toDouble(); // 5…45，焦距 f=10
String lensReadout(double u, [double f = kDragFocal]) {
  final head = '物距 ${figNum(u / f, 1)} 倍焦距：';
  return head +
      switch (lensImageKind(u, f)) {
        LensImageKind.realReduced => '倒立、缩小的实像。',
        LensImageKind.realSame => '倒立、等大的实像。',
        LensImageKind.realEnlarged => '倒立、放大的实像。',
        LensImageKind.none => '不成像，光线出来是平行的。',
        LensImageKind.virtualEnlarged => '正立、放大的虚像（在物体同侧）。',
      };
}

double dragHz(double p) => 1 + (p * 5).round().toDouble(); // 1…6 Hz
const List<double> kDragAmps = [10, 20, 30];
const List<String> kDragAmpNames = ['小', '中', '大'];
String waveReadout(double hz, int ampIdx) {
  final pitch = hz <= 2 ? '音调低' : (hz >= 5 ? '音调高' : '音调适中');
  return '1 秒内振动 ${hz.round()} 次（频率 ${hz.round()} Hz），$pitch；振幅${kDragAmpNames[ampIdx]}，响度${kDragAmpNames[ampIdx]}。';
}

// ───────── 组件 ─────────

class _DragFig extends StatelessWidget {
  const _DragFig({
    required this.id,
    required this.playLabel,
    required this.divisions,
    required this.valueLabel,
    required this.painter,
    required this.label,
    required this.readout,
  });
  final String id;
  final String playLabel;
  final int divisions;
  final String Function(double p) valueLabel;
  final FigurePainter Function(double p) painter;
  final String label;
  final String Function(double p) readout;

  @override
  Widget build(BuildContext context) => FigPlayer(
    id: id,
    playLabel: playLabel,
    divisions: divisions,
    initial: 0.5,
    valueLabel: valueLabel,
    builder: (context, p) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FigureCanvas(painter: painter(p), semanticLabel: label),
        FigReadout(readout(p), key: Key('$id-readout')),
      ],
    ),
  );
}

Widget reflectionDragFig() => _DragFig(
  id: 'drag-ref',
  playLabel: '转动',
  divisions: 14,
  valueLabel: (p) => '入射角 ${dragAngle(p).round()}°',
  painter: (p) => ReflectionPainter(focus: 'drag', value: dragAngle(p)),
  label: '图：拖动滑块改变入射角，反射角跟着变，始终等于入射角',
  readout: (p) => reflectionReadout(dragAngle(p)),
);

Widget refractionDragFig() => _DragFig(
  id: 'drag-rf',
  playLabel: '转动',
  divisions: 14,
  valueLabel: (p) => '入射角 ${dragAngle(p).round()}°',
  painter: (p) => RefractionPainter(focus: 'drag', value: dragAngle(p)),
  label: '图：拖动滑块改变入射角，光从空气斜射入水，折射角跟着变且小于入射角',
  readout: (p) => refractionReadout(dragAngle(p)),
);

Widget mirrorDragFig() => _DragFig(
  id: 'drag-mir',
  playLabel: '移动',
  divisions: 16,
  valueLabel: (p) => '物离镜 ${figNum(dragMirrorU(p) / 10, 1)} 格',
  painter: (p) => MirrorImagePainter(focus: 'drag', value: dragMirrorU(p)),
  label: '图：拖动滑块移动物体，平面镜里的像跟着移动，像到镜面的距离等于物到镜面的距离',
  readout: (p) => mirrorReadout(dragMirrorU(p)),
);

Widget lensDragFig() => _DragFig(
  id: 'drag-lens',
  playLabel: '移动',
  divisions: 40,
  valueLabel: (p) => '物距 ${figNum(dragLensU(p) / kDragFocal, 1)} 倍焦距',
  painter: (p) => LensImagePainter(focus: 'drag', value: dragLensU(p)),
  label: '图：拖动滑块改变物体到凸透镜的距离，像的位置、大小、正倒和虚实跟着变',
  readout: (p) => lensReadout(dragLensU(p)),
);

/// 频率用滑块，振幅用三个小按钮。
class WaveDragFig extends StatefulWidget {
  const WaveDragFig({super.key});
  @override
  State<WaveDragFig> createState() => _WaveDragFigState();
}

class _WaveDragFigState extends State<WaveDragFig> {
  int _amp = 1;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Text('振幅：'),
          Expanded(
            child: FigChips(
              id: 'drag-wave-amp',
              labels: kDragAmpNames,
              selected: _amp,
              onSelected: (i) => setState(() => _amp = i),
            ),
          ),
        ],
      ),
      _DragFig(
        id: 'drag-wave',
        playLabel: '加快',
        divisions: 5,
        valueLabel: (p) => '${dragHz(p).round()} Hz',
        painter: (p) => SoundPainter(focus: 'wave_drag', value: dragHz(p), value2: kDragAmps[_amp]),
        label: '图：一列 1 秒的波形，拖动滑块改变每秒振动次数，选按钮改变振幅',
        readout: (p) => waveReadout(dragHz(p), _amp),
      ),
    ],
  );
}
