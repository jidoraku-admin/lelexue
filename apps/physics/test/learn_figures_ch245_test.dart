// PH-IN-218：第 2、4、5 章学页配图——几何数值用课本公式核对，每张登记的图在 360 宽下不溢出、有读屏文字。
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/figures/ch02_figures.dart';
import 'package:lelexue_physics/learn/figures/ch04_figures.dart';
import 'package:lelexue_physics/learn/figures/ch05_figures.dart';
import 'package:lelexue_physics/learn/figures/fig_ch04.dart';
import 'package:lelexue_physics/learn/figures/fig_core.dart' show rad;
import 'package:lelexue_physics/learn/figures/fig_geom.dart';

void main() {
  group('第 2 章 声', () {
    test('回声测距：s = v·t ÷ 2（空气 2 s → 340 m；海水 4 s → 3000 m）', () {
      expect(echoDistance(speed: kSpeedAir, roundTripSec: 2), 340);
      expect(echoDistance(speed: kSpeedSeaWater, roundTripSec: 4), 3000);
    });

    test('波形：1 秒内的完整振动次数等于频率，振幅等于最大位移', () {
      expect(cyclesIn(5, 1), 5);
      var maxY = 0.0;
      var crossings = 0;
      double? prev;
      for (var i = 0; i <= 1000; i++) {
        final y = waveY(i / 1000, amp: 14, hz: 5);
        maxY = math.max(maxY, y.abs());
        if (prev != null && prev < 0 && y >= 0) crossings++;
        prev = y;
      }
      expect(maxY, closeTo(14, 0.05));
      expect(crossings, 4); // 起点 0 不计，上穿零点 4 次 + 起点 = 5 个完整周期
    });
  });

  group('第 4 章 光', () {
    test('反射角等于入射角（与法线夹角）', () {
      for (final th in [10.0, 30.0, 45.0, 60.0]) {
        final r = reflectionRays(th, 100);
        final incAngle = math.atan2(r.from.dx.abs(), r.from.dy.abs()) * 180 / math.pi;
        final refAngle = math.atan2(r.to.dx.abs(), r.to.dy.abs()) * 180 / math.pi;
        expect(incAngle, closeTo(th, 1e-9));
        expect(refAngle, closeTo(th, 1e-9));
        expect(r.from.dx, closeTo(-r.to.dx, 1e-9)); // 入射与反射在法线两侧
      }
    });

    test('反射向量法与反射角法一致', () {
      final d = (x: math.sin(math.pi / 6), y: -math.cos(math.pi / 6));
      final out = reflectDir(d, (x: 0.0, y: 1.0));
      expect(out.x, closeTo(d.x, 1e-12));
      expect(out.y, closeTo(-d.y, 1e-12));
    });

    test('平面镜：像与物到镜面等距；反射点使入射角等于反射角', () {
      expect(mirrorImageX(-80), 80);
      const obj = Offset(-80, 20), eye = Offset(-30, 64);
      final py = mirrorReflectionPointY(obj, eye);
      // 物→P、P→眼 与镜面法线（水平）的夹角相等
      final a = math.atan2((py - obj.dy).abs(), obj.dx.abs());
      final b = math.atan2((eye.dy - py).abs(), eye.dx.abs());
      expect(a, closeTo(b, 1e-9));
    });

    test('折射：空气→水，折射角小于入射角；垂直入射不偏折；视深 = 实深 ÷ n', () {
      for (final th in [20.0, 40.0, 60.0]) {
        final r = refractAngle(th, kNAir, kNWater)!;
        expect(r, lessThan(th));
        expect(kNAir * math.sin(rad(th)), closeTo(kNWater * math.sin(rad(r)), 1e-9));
      }
      expect(refractAngle(0, kNAir, kNWater), 0);
      expect(apparentDepth(1.33, kNWater), closeTo(1.0, 1e-12));
      expect(apparentDepth(1.0, kNWater), lessThan(1.0)); // 水池看起来变浅
    });

    test('色散：红光偏折最少，紫光最多，依次增大', () {
      final s = prismSpectrum();
      for (var i = 1; i < s.length; i++) {
        expect(s[i].deviationDeg, greaterThan(s[i - 1].deviationDeg));
      }
      expect(kRainbowNames.first, '红');
      expect(kRainbowNames.last, '紫');
    });

    test('影子与小孔成像按相似三角形', () {
      expect(pinholeImageHeight(10, 20, 10), 5); // 倒立、缩小
      expect(pinholeImageHeight(10, 10, 20), 20);
    });
  });

  group('第 5 章 透镜', () {
    const f = 10.0;
    test('成像性质随物距：u>2f 缩小实像，2f>u>f 放大实像，u<f 放大虚像', () {
      expect(lensImageKind(30, f), LensImageKind.realReduced);
      expect(lensImageKind(20, f), LensImageKind.realSame);
      expect(lensImageKind(15, f), LensImageKind.realEnlarged);
      expect(lensImageKind(10, f), LensImageKind.none);
      expect(lensImageKind(6, f), LensImageKind.virtualEnlarged);
    });

    test('透镜公式 1/u + 1/v = 1/f，物距越大实像越小', () {
      for (final u in [12.0, 15.0, 20.0, 30.0, 50.0]) {
        final v = lensImageDistance(u, f)!;
        expect(1 / u + 1 / v, closeTo(1 / f, 1e-12));
        expect(v, greaterThan(0)); // 实像在另一侧
      }
      var last = double.infinity;
      for (final u in [15.0, 20.0, 30.0, 50.0]) {
        final m = lensMagnification(u, f)!.abs();
        expect(m, lessThan(last));
        last = m;
      }
      final virt = lensImageDistance(6, f)!;
      expect(virt, lessThan(0)); // 虚像与物同侧
      expect(lensMagnification(6, f)!, greaterThan(1)); // 正立、放大
    });

    test('三条特殊光线交于像点（过光心的与平行过焦点的）', () {
      const u = 30.0, h = 3.5;
      final p = lensImagePoint(u, h, f)!;
      // 过光心：y = -h/u · x
      expect(p.y, closeTo(-h / u * p.x, 1e-12));
      // 平行光线经透镜折向右焦点：高度 h → 在 x 处 h(1 - x/f)
      expect(parallelRayHeightAfter(h, f, p.x), closeTo(p.y, 1e-12));
    });

    test('凸透镜会聚、凹透镜发散', () {
      expect(parallelRayHeightAfter(10, 50, 50), closeTo(0, 1e-12)); // 过焦点
      expect(parallelRayHeightAfter(10, 50, 25).abs(), lessThan(10));
      expect(parallelRayHeightAfter(10, -50, 25).abs(), greaterThan(10));
    });

    test('眼睛：近视像在视网膜前、远视在后；凹透镜矫正近视，凸透镜矫正远视', () {
      const retina = 130.0;
      expect(eyeCondition(100, retina), EyeCondition.myopia);
      expect(eyeCondition(170, retina), EyeCondition.hyperopia);
      expect(eyeCondition(retina, retina), EyeCondition.normal);
      const gap = 80.0;
      final fm = correctionLensFocal(fEye: 100, retina: retina, gap: gap);
      final fh = correctionLensFocal(fEye: 170, retina: retina, gap: gap);
      expect(fm, lessThan(0));
      expect(fh, greaterThan(0));
      expect(eyeFocusDistance(fEye: 100, fLens: fm, gap: gap), closeTo(retina, 1e-9));
      expect(eyeFocusDistance(fEye: 170, fLens: fh, gap: gap), closeTo(retina, 1e-9));
    });

    test('看近处晶状体变厚（焦距变短）', () {
      expect(eyeFocalForObject(180, 130), lessThan(130));
      expect(eyeFocalForObject(1e9, 130), closeTo(130, 1e-3));
    });

    test('望远镜：倍率 = 物镜焦距 ÷ 目镜焦距；视角变大', () {
      expect(telescopeMagnification(110, 40), closeTo(2.75, 1e-12));
      expect(telescopeLength(110, 40), 150);
      final exit = telescopeExitAngleDeg(110, 40, 5);
      expect(exit, greaterThan(5));
      expect(math.tan(rad(exit)) / math.tan(rad(5)), closeTo(110 / 40, 1e-9));
    });
  });

  group('登记的图', () {
    final all = <String, Widget Function()>{...ch02CodeFigures, ...ch04CodeFigures, ...ch05CodeFigures};

    test('三章 JSON 里的 code 配图都已登记，且没有残留旧 svg', () {
      for (final ch in ['02', '04', '05']) {
        final d = jsonDecode(File('assets/pep/g8a/learn/ch$ch.json').readAsStringSync()) as Map<String, dynamic>;
        for (final l in d['lessons'] as List) {
          for (final s in (l as Map)['screens'] as List) {
            final fig = (s as Map)['figure'] as String?;
            if (fig == null) continue;
            expect(fig.startsWith('code:'), isTrue, reason: '$ch 仍有旧图 $fig');
            expect(all.containsKey(fig.substring(5)), isTrue, reason: '未登记 $fig');
          }
        }
      }
    });

    for (final e in all.entries) {
      testWidgets('${e.key} 在 360 宽下不溢出，读屏文字以「图：」开头', (t) async {
        final h = t.ensureSemantics();
        await t.binding.setSurfaceSize(const Size(360, 640));
        await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: e.value()))));
        expect(t.takeException(), isNull);
        final box = t.getSize(find.byType(CustomPaint).first);
        expect(box.width, lessThanOrEqualTo(360));
        expect(find.bySemanticsLabel(RegExp('^图：')), findsOneWidget);
        h.dispose();
        await t.binding.setSurfaceSize(null);
      });
    }
  });
}
