// PH-IN-173：复验剩余项——摄影棚、控温台各入口考验题互不重复；直线传播对照复述自己试过的孔位；控温台结算标题可区分。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/template_checks.dart';

Map<String, dynamic> _bank(String f) =>
    jsonDecode(File('assets/pep/g8a/data/$f').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _picked(String file, String lesson, int seed) {
  final bank = [
    for (final q in _bank(file)['questions'] as List)
      Map<String, dynamic>.from(q as Map),
  ];
  final spec = CheckSpec(
    bankId: 'x',
    count: 2,
    knowledgeIds: [lesson],
    seed: seed,
  );
  return {for (final q in pickChecks(bank, spec, seed: seed)) q['prompt'] as String};
}

void main() {
  test('摄影棚三个场景入口的考验题互不相同，也不再是概念关的题', () {
    final concept = {
      for (final q in _bank('ch05-lens-concept.json')['questions'] as List)
        (q as Map)['prompt'] as String,
    };
    final sets = [
      _picked('ch05-camera-check.json', 'cam-c1', 1),
      _picked('ch05-camera-check.json', 'cam-p1', 2),
      _picked('ch05-camera-check.json', 'cam-m1', 3),
    ];
    final all = <String>{};
    for (final s in sets) {
      expect(s.length, 2);
      expect(s.intersection(all), isEmpty);
      expect(s.intersection(concept), isEmpty);
      all.addAll(s);
    }
  });

  test('控温台熔化、沸腾、Boss 入口的考验题互不相同，也不含温度计题', () {
    final base = {
      for (final q in _bank('ch03-temperature-concept.json')['questions'] as List)
        (q as Map)['prompt'] as String,
    };
    final sets = [
      _picked('ch03-heat-check.json', 'heat-melt', 2),
      _picked('ch03-heat-check.json', 'heat-boil', 1),
      _picked('ch03-heat-check.json', 'heat-boss', 4),
    ];
    final all = <String>{};
    for (final s in sets) {
      expect(s.length, 2);
      expect(s.intersection(all), isEmpty);
      expect(s.intersection(base), isEmpty);
      all.addAll(s);
    }
  });

  test('控温台同名「水」场景在结算里有各自的标题', () {
    final scenes = (_bank('heat_control.json')['scenes'] as List)
        .cast<Map<String, dynamic>>();
    final waters = [
      for (final s in scenes)
        if ((s['substance'] as Map)['name'] == '水') s,
    ];
    expect(waters.length, greaterThan(3));
    final titles = [for (final s in waters) s['title']];
    expect(titles.every((t) => t is String && t.isNotEmpty), isTrue);
    expect(titles.toSet().length, titles.length);
  });

  test('PH-IN-174：摄影棚三个专用入口场景的焦距与起点，不与总览前 5 关重复', () {
    final scenes = (_bank('camera_studio.json')['scenes'] as List)
        .cast<Map<String, dynamic>>();
    String key(Map<String, dynamic> s) => '${s['f']}|${s['start']}|${s['uRange']}';
    final overview = [
      for (final s in scenes..sort((a, b) => (a['order'] as int).compareTo(b['order'] as int)))
        key(s),
    ].take(5).toSet();
    for (final id in ['c3', 'p3', 'm3']) {
      final s = scenes.firstWhere((e) => e['id'] == id);
      expect(overview.contains(key(s)), isFalse, reason: id);
    }
  });
}
