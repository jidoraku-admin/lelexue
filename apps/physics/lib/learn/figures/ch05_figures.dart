// 第 5 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 5 章配图的人改本文件；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'fig_ch05.dart';
import 'ch245_drag.dart';
import 'fig_core.dart';

final Map<String, Widget Function()> ch05CodeFigures = {
  'ch05_lens_scene': () => FigureCanvas(painter: const LensConceptPainter(focus: 'scene'), semanticLabel: '图：放大镜把字放大，近视眼镜让脸看起来变小'),
  'ch05_lens_concept': () => FigureCanvas(painter: const LensConceptPainter(), semanticLabel: '图：凸透镜使平行光会聚，凹透镜使平行光发散'),
  'ch05_lens_axis': () => FigureCanvas(painter: const LensConceptPainter(focus: 'axis'), semanticLabel: '图：透镜的主光轴和光心，过光心的光线方向不变'),
  'ch05_lens_ask': () => FigureCanvas(painter: const LensConceptPainter(focus: 'ask'), semanticLabel: '图：平行光射向透镜，穿过后会怎样待判断'),
  'ch05_rows_trio': () => FigureCanvas(painter: const LensRowsPainter(), semanticLabel: '图：照相机成倒立缩小的实像，投影仪成倒立放大的实像，放大镜成正立放大的虚像'),
  'ch05_image_near_ask': () => FigureCanvas(painter: const LensImagePainter(focus: 'near_ask'), semanticLabel: '图：物体放在凸透镜焦点以内，成什么像待判断'),
  'ch05_image_far': () => FigureCanvas(painter: const LensImagePainter(focus: 'far'), semanticLabel: '图：物体在二倍焦距以外，成倒立缩小的实像'),
  'ch05_rows_move': () => FigureCanvas(painter: const LensRowsPainter(focus: 'move'), semanticLabel: '图：物距越大，成的实像越小；物体在焦点内成虚像'),
  'ch05_rows_move_ask': () => FigureCanvas(painter: const LensRowsPainter(focus: 'move_ask'), semanticLabel: '图：物体放在凸透镜前两个不同的距离'),
  'ch05_eye_myopia': () => FigureCanvas(painter: const EyePainter(focus: 'myopia'), semanticLabel: '图：近视眼看远处，像成在视网膜前'),
  'ch05_eye_both': () => FigureCanvas(painter: const EyePainter(focus: 'both'), semanticLabel: '图：近视眼戴凹透镜、远视眼戴凸透镜后，像成在视网膜上'),
  'ch05_eye_acc': () => FigureCanvas(painter: const EyePainter(focus: 'accommodate'), semanticLabel: '图：看远处晶状体变薄，看近处晶状体变厚'),
  'ch05_eye_ask': () => FigureCanvas(painter: const EyePainter(focus: 'ask'), semanticLabel: '图：近视眼看远处，像成在视网膜前'),
  'ch05_tele': () => FigureCanvas(painter: const TelescopePainter(), semanticLabel: '图：望远镜的物镜成缩小的像，目镜把这个像再放大'),
  'ch05_lens_drag': lensDragFig,
};
