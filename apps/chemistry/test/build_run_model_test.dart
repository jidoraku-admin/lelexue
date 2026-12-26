import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';

const _buildFiles = [
  'chemistry_unit2_build.json',
  'chemistry_more_build.json',
  'chemistry_unit4_build.json',
  'chemistry_unit4_5_build.json',
];

List<BuildQuestion> _allBuilds() => [
  for (final f in _buildFiles)
    ...parseBuildQuestions(File('assets/rj/g9a/data/$f').readAsStringSync()),
];

Map<String, BuildRunSpec> _runs() => parseBuildRunSpecs(
  File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
);

void main() {
  final builds = _allBuilds();
  final runs = _runs();
  BuildQuestion q(String key) =>
      builds.firstWhere((b) => buildRunKey(b) == key);

  test('15 道搭建题（含课题3搭化学式 7 题）全部有运行数据，buildKey 与题目一一对应', () {
    expect(builds.map(buildRunKey).toSet(), {
      'B2-1', 'B2-2', 'B2-3', 'B4-4', 'B6-1', 'X4-4', 'X4-1', 'X5-1', //
      'F4-1', 'F4-2', 'F4-3', 'F4-4', 'F4-5', 'F4-6', 'F4-7', //
    });
    expect(runs.keys.toSet(), builds.map(buildRunKey).toSet());
  });

  test('展示标题不含内部编号，title 仍保留编号作键', () {
    for (final b in builds) {
      expect(b.displayTitle, isNot(matches(RegExp(r'^[A-Z]+\d+-\d+'))));
      expect(b.title, startsWith(buildRunKey(b)));
    }
    expect(q('B2-1').displayTitle, '排水法收集氧气的装配');
  });

  test('每条 failReason 的槽位、错误部件都真实存在且不是正解；场景都在库中', () {
    for (final b in builds) {
      final spec = runs[buildRunKey(b)]!;
      validateRunSpec(b, spec);
      expect(kRunSceneKeys, contains(spec.ok.sceneKey));
      for (final f in spec.failReasons) {
        expect(kRunSceneKeys, contains(f.sceneKey));
      }
    }
  });

  test('B2-1：装对出 ok 场景', () {
    final b = q('B2-1');
    final o = resolveRun(b, b.solution, runs['B2-1']!);
    expect(o.ok, isTrue);
    expect(o.scene.sceneKey, 'bubbles');
    expect(o.reasons, isEmpty);
  });

  test('B2-1：把 sl2 装成 p4 出「气体跑掉」并标出 sl2', () {
    final b = q('B2-1');
    final o = resolveRun(b, {...b.solution, 'sl2': 'p4'}, runs['B2-1']!);
    expect(o.ok, isFalse);
    expect(o.scene.sceneKey, 'gas_leak');
    expect(o.wrongSlots, {'sl2'});
    expect(o.reasons.map((r) => r.slotId), ['sl2']);
  });

  test('空着、过多与非法部件都判错；未匹配原因时只给「没有现象」，不泄露答案', () {
    final b = q('B2-1');
    final spec = runs['B2-1']!;
    final empty = resolveRun(b, const {}, spec);
    expect(empty.ok, isFalse);
    expect(empty.wrongSlots.length, b.solution.length);
    final missing = Map.of(b.solution)..remove('sl3');
    final o1 = resolveRun(b, missing, spec);
    expect(o1.ok, isFalse);
    expect(o1.scene.sceneKey, 'still');
    expect(o1.reasons, isEmpty);
    final o2 = resolveRun(b, {...b.solution, 'sl3': 'zzz'}, spec);
    expect(o2.ok, isFalse);
  });

  test('多处装错时逐条给出原因，与装配顺序无关', () {
    final b = q('B2-1');
    final a = {...b.solution, 'sl2': 'p4', 'sl4': 'p7'};
    final reversed = Map.fromEntries(a.entries.toList().reversed);
    final o1 = resolveRun(b, a, runs['B2-1']!);
    final o2 = resolveRun(b, reversed, runs['B2-1']!);
    expect(o1.reasons.map((r) => r.slotId).toSet(), {'sl2', 'sl4'});
    expect(o2.reasons.map((r) => r.slotId).toSet(), {'sl2', 'sl4'});
    expect(o1.wrongSlots, o2.wrongSlots);
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseBuildRunSpecs('不是 JSON'), throwsFormatException);
    expect(() => parseBuildRunSpecs('{}'), throwsFormatException);
    String one(String scene, [String fails = '']) =>
        '{"runs":[{"buildKey":"K","ok":{"sceneKey":"bubbles","caption":"c"},'
        '"failReasons":[{"slotId":"s","sceneKey":"$scene","message":"m"}$fails]}]}';
    expect(parseBuildRunSpecs(one('bubbles')).length, 1);
    expect(() => parseBuildRunSpecs(one('不存在的场景')), throwsFormatException);
    final dup = one('bubbles').replaceFirst(
      '"runs":[',
      '"runs":[{"buildKey":"K","ok":{"sceneKey":"bubbles","caption":"c"},'
          '"failReasons":[{"slotId":"s","sceneKey":"still","message":"m"}]},',
    );
    expect(() => parseBuildRunSpecs(dup), throwsFormatException);
    expect(
      () => parseBuildRunSpecs(
        '{"runs":[{"buildKey":"K","ok":{"sceneKey":"bubbles","caption":"c"},"failReasons":[]}]}',
      ),
      throwsFormatException,
    );
  });

  test('交叉校验：不存在的槽位、不存在的部件、把正解当错误部件都被拒绝', () {
    final b = q('B2-1');
    BuildRunSpec spec(String slot, String? part) => BuildRunSpec(
      buildKey: 'B2-1',
      ok: const RunScene(sceneKey: 'bubbles', caption: 'c'),
      failReasons: [
        FailReason(
          slotId: slot,
          wrongPartId: part,
          sceneKey: 'still',
          message: 'm',
        ),
      ],
    );
    expect(() => validateRunSpec(b, spec('slX', null)), throwsFormatException);
    expect(() => validateRunSpec(b, spec('sl2', 'pX')), throwsFormatException);
    expect(() => validateRunSpec(b, spec('sl2', 'p3')), throwsFormatException);
    validateRunSpec(b, spec('sl2', 'p4'));
  });
}
