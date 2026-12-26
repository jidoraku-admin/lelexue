import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';

/// 走查补题：第四单元化学式搭建、第五单元配平各补到一局，每题都能做对、错的会被拒绝。
void main() {
  final tasks = parseParticleTasks(
    File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
  );
  ParticleTask t(String id) => tasks.firstWhere((x) => x.id == id);

  final solutions = <String, Map<String, int>>{
    'particle-u05-water': {'h2': 2, 'o2': 1, 'h2o': 2},
    'particle-u05-mg': {'mg': 2, 'o2': 1, 'mgo': 2},
    'particle-u05-p': {'p': 4, 'o2': 5, 'p2o5': 2},
    'particle-u05-electrolysis': {'h2o': 2, 'h2': 2, 'o2': 1},
    'particle-u05-fe': {'fe': 3, 'o2': 2, 'fe3o4': 1},
    'particle-u04-formula': {'c': 1, 'o': 2},
    'particle-u04-formula-water': {'h': 2, 'o': 1},
    'particle-u04-formula-o2': {'o': 2},
    'particle-u04-formula-h2': {'h': 2},
    'particle-u04-formula-h2o2': {'h': 2, 'o': 2},
    'particle-u04-formula-so2': {'s': 1, 'o': 2},
    'particle-u04-formula-p2o5': {'p': 2, 'o': 5},
  };

  for (final e in solutions.entries) {
    test('${e.key}：标准答案通过，少放一个不通过', () {
      expect(judgeParticle(t(e.key), e.value).ok, isTrue);
      final wrong = {...e.value};
      final k = wrong.keys.first;
      wrong[k] = wrong[k]! + 1;
      expect(judgeParticle(t(e.key), wrong).ok, isFalse);
    });
  }

  test('每个单元至少 3 道粒子台题', () {
    int count(String u) =>
        tasks.where((x) => x.knowledgePointId.contains('.$u.')).length;
    expect(count('u04'), greaterThanOrEqualTo(3));
    expect(count('u05'), greaterThanOrEqualTo(3));
  });
}
