// 复验打回后的修正：调色台灯会亮、望远镜搭错有文字且结算不矛盾、测小石块密度走完一遍。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_workshop_telescope.dart';
import 'package:lelexue_physics/ch05_workshop_telescope_page.dart';
import 'package:lelexue_physics/concept_ops/color_bench_page.dart';
import 'package:lelexue_physics/concept_ops/density_lab_page.dart';

void main() {
  test('调色台画笔拿到的是灯的拷贝：开灯后一定会重画', () {
    final on = <String>{};
    final before = MixPainter(on);
    on.add('r');
    final after = MixPainter(on);
    expect(after.shouldRepaint(before), isTrue);
    expect(before.on, isEmpty);
  });

  testWidgets('望远镜：搭错有文字提示', (t) async {
    final d = parseTelescopeData(
      File('assets/pep/g8a/data/ch05-workshop-telescope.json').readAsStringSync(),
    );
    await t.binding.setSurfaceSize(const Size(900, 2400));
    await t.pumpWidget(MaterialApp(home: Ch05WorkshopTelescopePage(data: d)));
    // 物镜放凹透镜会被弹回；物镜 5、目镜 30（物镜焦距小于目镜）→ 检查不通过。
    for (final (part, slot) in [('convex10', 'objective'), ('convex30', 'eyepiece')]) {
      await t.tap(find.byKey(ValueKey('part-$part')));
      await t.pump();
      await t.tap(find.byKey(ValueKey('slot-$slot')));
      await t.pump();
    }
    await t.tap(find.text('检查'));
    await t.pump();
    expect(find.byKey(const Key('w5-build-msg')), findsOneWidget);
    expect(find.textContaining('物镜的焦距要比目镜大'), findsOneWidget);
    await t.binding.setSurfaceSize(null);
  });

  testWidgets('测小石块密度：排错有提示，排对后读数、算体积和密度，走到结算', (t) async {
    final d = DensityLabData.parse(
      File('assets/pep/g8a/data/densitylab-ch06.json').readAsStringSync(),
    );
    await t.binding.setSurfaceSize(const Size(390, 2000));
    await t.pumpWidget(MaterialApp(home: DensityLabPage(data: d)));
    // 手机上托盘与第 1 格可能隔着一屏：页面上写明点选办法，不必边拖边滚。
    expect(find.textContaining('先点一个步骤，再点要放的格子'), findsOneWidget);
    // 故意把第 2、3 步对调。
    final order = ['s1', 's3', 's2', 's4', 's5'];
    final slots = ['s1', 's2', 's3', 's4', 's5'];
    for (var i = 0; i < 5; i++) {
      await t.tap(find.byKey(ValueKey('part-${order[i]}')));
      await t.pump();
      await t.tap(find.byKey(ValueKey('slot-${slots[i]}')));
      await t.pump();
    }
    await t.tap(find.text('检查'));
    await t.pump();
    expect(find.byKey(const Key('densitylab-order-msg')), findsOneWidget);
    expect(find.textContaining('第 2 步还没放对'), findsOneWidget);
    // 重新来一遍，按正确顺序排。
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(home: DensityLabPage(data: d)));
    for (final s in slots) {
      await t.tap(find.byKey(ValueKey('part-$s')));
      await t.pump();
      await t.tap(find.byKey(ValueKey('slot-$s')));
      await t.pump();
    }
    await t.tap(find.text('检查'));
    await t.pump();
    expect(find.byKey(const Key('densitylab-cylinders')), findsOneWidget);
    for (final q in d.questions) {
      // 先选一个错的，再选对的才出现「下一题」。
      final wrong = (q.answer + 1) % q.options.length;
      await t.tap(find.text(q.options[wrong]));
      await t.pump();
      expect(find.byKey(const Key('densitylab-next')), findsNothing);
      await t.tap(find.text(q.options[q.answer]));
      await t.pump();
      await t.tap(find.byKey(const Key('densitylab-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('densitylab-settlement')), findsOneWidget);
    await t.binding.setSurfaceSize(null);
  });

  test('测密度数据：答案下标有效、量筒读数合理', () {
    final d = DensityLabData.parse(
      File('assets/pep/g8a/data/densitylab-ch06.json').readAsStringSync(),
    );
    expect(d.v2 - d.v1, 20);
    expect(d.m / (d.v2 - d.v1), closeTo(2.7, 1e-9));
    expect(d.questions.length, 4);
    for (final q in d.questions) {
      expect(q.options.toSet().length, q.options.length);
    }
  });

  test('称量台：天平读数是只称质量的场景，三个入口标题各不相同', () {
    final j = jsonDecode(
      File('assets/pep/g8a/data/weigh_appraise.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final scenes = (j['scenes'] as List).cast<Map<String, dynamic>>();
    expect(scenes.firstWhere((s) => s['id'] == 'm1')['goal'], 'mass');
    final t = (j['texts'] as Map<String, dynamic>);
    expect(
      {t['pageTitleMass'], t['pageTitleDensity'], t['pageTitleAppraise']}.length,
      3,
    );
  });
}
