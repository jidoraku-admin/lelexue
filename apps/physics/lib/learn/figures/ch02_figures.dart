// 第 2 章学页「代码画的配图」登记表：键是 figure 里 code: 后面的名字，值是构造函数。
// 只由负责第 2 章配图的人改本文件；约定见 docs/planning/physics-code-figure-conventions.md。
import 'package:material_ui/material_ui.dart';

import 'fig_ch02.dart';
import 'ch245_drag.dart';
import 'fig_core.dart';

final Map<String, Widget Function()> ch02CodeFigures = {
  'ch02_drum': () => FigureCanvas(painter: const SoundPainter(focus: 'drum'), semanticLabel: '图：敲鼓时鼓面振动，鼓面上的米粒跳起；停手后不再跳'),
  'ch02_bell': () => FigureCanvas(painter: const SoundPainter(focus: 'bell'), semanticLabel: '图：抽气罩里的闹钟，抽走空气后声音越来越小，真空不能传声'),
  'ch02_echo': () => FigureCanvas(painter: const SoundPainter(focus: 'echo'), semanticLabel: '图：声音从人到墙再返回走了往返两趟，距离是总路程的一半'),
  'ch02_moon': () => FigureCanvas(painter: const SoundPainter(focus: 'moon'), semanticLabel: '图：月球表面没有空气，两名宇航员之间是真空'),
  'ch02_strings': () => FigureCanvas(painter: const SoundPainter(focus: 'strings'), semanticLabel: '图：粗弦振动慢声音低沉，细弦振动快声音尖细'),
  'ch02_wave_both': () => FigureCanvas(painter: const SoundPainter(focus: 'both'), semanticLabel: '图：上面两列波频率不同，下面两列波振幅不同'),
  'ch02_wave_amp': () => FigureCanvas(painter: const SoundPainter(focus: 'amp'), semanticLabel: '图：两列快慢相同、振幅大小不同的波形'),
  'ch02_bat': () => FigureCanvas(painter: const SoundPainter(focus: 'bat'), semanticLabel: '图：蝙蝠发出超声，遇到墙反射回来，靠回声判断位置'),
  'ch02_sonar': () => FigureCanvas(painter: const SoundPainter(focus: 'sonar'), semanticLabel: '图：船向海底发出超声，往返 4 秒，水深等于声速乘时间的一半'),
  'ch02_sonar_ask': () => FigureCanvas(painter: const SoundPainter(focus: 'sonar_ask'), semanticLabel: '图：船向海底发出超声，往返 4 秒，水深未知'),
  'ch02_noise': () => FigureCanvas(painter: const SoundPainter(focus: 'noise'), semanticLabel: '图：马路边的施工声传到窗边的人，让人难以入睡'),
  'ch02_db': () => FigureCanvas(painter: const SoundPainter(focus: 'db'), semanticLabel: '图：分贝刻度，睡眠不超过 50、工作学习不超过 70、保护听力不超过 90'),
  'ch02_route_scene': () => FigureCanvas(painter: const SoundPainter(focus: 'route_scene'), semanticLabel: '图：马路边的车辆、隔音板和住宅'),
  'ch02_routes': () => FigureCanvas(painter: const SoundPainter(focus: 'routes'), semanticLabel: '图：声源、传播途径、人耳三处分别控制噪声'),
  'ch02_box': () => FigureCanvas(painter: const SoundPainter(focus: 'box'), semanticLabel: '图：隔音盒里的闹钟，盒外听到的声音变弱'),
  'ch02_wave_drag': () => const WaveDragFig(),
};
