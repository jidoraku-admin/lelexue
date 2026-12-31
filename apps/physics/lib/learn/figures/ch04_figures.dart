// 第 4 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 4 章配图的人改本文件；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'fig_ch04.dart';
import 'ch245_drag.dart';
import 'fig_core.dart';

final Map<String, Widget Function()> ch04CodeFigures = {
  'ch04_beam': () => FigureCanvas(painter: const StraightLightPainter(focus: 'beam'), semanticLabel: '图：光从光源沿直线传播形成一束光'),
  'ch04_boards': () => FigureCanvas(painter: const StraightLightPainter(focus: 'boards'), semanticLabel: '图：几块挡板排成一列，光要穿过每块板上的孔'),
  'ch04_shadow': () => FigureCanvas(painter: const StraightLightPainter(focus: 'shadow'), semanticLabel: '图：光沿直线传播，不透明物体后面形成影子；小孔成倒立的像'),
  'ch04_pinhole': () => FigureCanvas(painter: const StraightLightPainter(focus: 'pinhole'), semanticLabel: '图：小孔成像，光沿直线穿过小孔，像是倒立的'),
  'ch04_ray': () => FigureCanvas(painter: const StraightLightPainter(focus: 'ray'), semanticLabel: '图：用带箭头的直线表示光的传播路径和方向，叫光线'),
  'ch04_setup': () => FigureCanvas(painter: const StraightLightPainter(focus: 'setup'), semanticLabel: '图：光源、小孔和光屏排成一条直线'),
  'ch04_ref_scene': () => FigureCanvas(painter: const ReflectionPainter(focus: 'scene'), semanticLabel: '图：手电筒的光照到镜子上反弹到墙上'),
  'ch04_ref_angle': () => FigureCanvas(painter: const ReflectionPainter(focus: 'angle'), semanticLabel: '图：入射角等于反射角，入射光线、反射光线和法线在同一平面内'),
  'ch04_ref_angle30': () => FigureCanvas(painter: const ReflectionPainter(focus: 'angle30'), semanticLabel: '图：入射角 30 度，反射光线在哪里待判断'),
  'ch04_ref_diffuse': () => FigureCanvas(painter: const ReflectionPainter(focus: 'diffuse'), semanticLabel: '图：镜面反射和漫反射的比较'),
  'ch04_mir_scene': () => FigureCanvas(painter: const MirrorImagePainter(focus: 'scene'), semanticLabel: '图：人站在平面镜前，像在镜子后面'),
  'ch04_mir_distance': () => FigureCanvas(painter: const MirrorImagePainter(focus: 'distance'), semanticLabel: '图：平面镜成像，像到镜面的距离等于物到镜面的距离'),
  'ch04_mir_ask': () => FigureCanvas(painter: const MirrorImagePainter(focus: 'ask'), semanticLabel: '图：人离平面镜 2 米，像在哪里待判断'),
  'ch04_rf_chop': () => FigureCanvas(painter: const RefractionPainter(focus: 'chopstick'), semanticLabel: '图：筷子斜插入水中，看起来像折断了'),
  'ch04_rf_ray': () => FigureCanvas(painter: const RefractionPainter(focus: 'ray'), semanticLabel: '图：光从空气斜射入水中，折射角小于入射角'),
  'ch04_rf_ask': () => FigureCanvas(painter: const RefractionPainter(focus: 'ask'), semanticLabel: '图：光线斜射向水面，进入水里会怎样待判断'),
  'ch04_ds_rainbow': () => FigureCanvas(painter: const DispersionPainter(focus: 'rainbow'), semanticLabel: '图：太阳光经水滴色散形成彩虹'),
  'ch04_ds_prism': () => FigureCanvas(painter: const DispersionPainter(focus: 'prism'), semanticLabel: '图：白光经三棱镜分解成红橙黄绿蓝靛紫七色光'),
  'ch04_ref_drag': reflectionDragFig,
  'ch04_rf_drag': refractionDragFig,
  'ch04_mir_drag': mirrorDragFig,
};
