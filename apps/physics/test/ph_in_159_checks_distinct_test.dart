// PH-IN-159：共用同一题库的几个玩法，考验题不能完全一样。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/templates/template_checks.dart';

List<String> _picked(String bankFile, int seed, int count) {
  final raw = jsonDecode(
    File('assets/pep/g8a/data/$bankFile').readAsStringSync(),
  );
  final bank = [
    for (final q in (raw is List ? raw : raw['questions'] as List))
      q as Map<String, dynamic>,
  ];
  final spec = CheckSpec(
    bankId: 'x',
    count: count,
    knowledgeIds: const [],
    seed: seed,
  );
  return [
    for (final q in pickChecks(bank, spec, seed: seed)) q['prompt'] as String,
  ]..sort();
}

void main() {
  bossOpening();
  test('控温台四个入口（总览、熔化、沸腾、Boss）的考验题两两不同', () {
    final sets = [
      for (final seed in [0, 1, 2, 4])
        _picked('ch03-temperature-concept.json', seed, 2).join('|'),
    ];
    expect(sets.toSet().length, 4, reason: '$sets');
  });

  test('PH-IN-167：摄影棚四个入口、称量台三个入口的考验题不全相同', () {
    final cam = [
      for (final seed in [0, 1, 2, 3])
        _picked('ch05-lens-concept.json', seed, 2).join('|'),
    ];
    final weigh = [
      for (final seed in [0, 1, 2])
        _picked('ch06-mass-density.json', seed, 2).join('|'),
    ];
    // 题库题量有限，允许偶尔撞一组，但不能再四个/三个入口全是同两题。
    expect(cam.toSet().length, greaterThanOrEqualTo(3), reason: '$cam');
    expect(weigh.toSet().length, greaterThanOrEqualTo(2), reason: '$weigh');
  });

  test('调音台三个入口（总览、第 1 节、Boss）的考验题两两不同', () {
    final sets = [
      for (final seed in [0, 1, 2])
        _picked('ch02-sound-concept.json', seed, 2).join('|'),
    ];
    expect(sets.toSet().length, 3, reason: '$sets');
  });
}

void bossOpening() {
  testWidgets('第二章 Boss 的开场不是练习的第一个音', (t) async {
    final src = File('assets/pep/g8a/data/pitch_console.json')
        .readAsStringSync();
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    Future<void> open(List<String>? order) async {
      await t.pumpWidget(
        MaterialApp(
          home: PitchConsolePage(source: src, sceneOrder: order),
        ),
      );
      await t.pump();
    }

    await open(null);
    expect(find.textContaining('600 Hz'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await open(const ['b1', 'l2', 'p2', 'l1', 'p1']);
    expect(find.textContaining('700 Hz'), findsWidgets);
    expect(find.textContaining('600 Hz'), findsNothing);
  });
}
