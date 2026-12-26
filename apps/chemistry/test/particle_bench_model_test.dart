import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';

List<ParticleTask> _real() => parseParticleTasks(
  File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
);

ParticleTask _byId(String id) => _real().firstWhere((t) => t.id == id);


/// 搭化学式的个数规则（已改走拖拽搭建，数据里不再有）：仅作粒子台判定与页面的测试夹具。
const _co2Raw =
    '{"tasks":[{"id":"particle-u04-formula","knowledgePointId":"chemistry.g9.v1.u04.k007","title":"积木搭化学式：搭出一个二氧化碳分子","explain":"一个二氧化碳分子由 1 个碳原子和 2 个氧原子构成。",'
    '"particles":[{"id":"c","label":"碳原子 C","atoms":{"C":1}},{"id":"o","label":"氧原子 O","atoms":{"O":1}}],'
    '"rules":[{"type":"count_equals","hint":"碳原子的个数再想想。","args":{"particle":"c","count":1}},'
    '{"type":"count_equals","hint":"氧原子的个数再想想。","args":{"particle":"o","count":2}}]}]}';

void main() {
  test('配平：2H2+O2→2H2O 通过；未配平、非最简、缺项不通过', () {
    final t = _byId('particle-u05-water');
    expect(judgeParticle(t, {'h2': 2, 'o2': 1, 'h2o': 2}).ok, isTrue);
    expect(judgeParticle(t, {'h2': 1, 'o2': 1, 'h2o': 1}).ok, isFalse);
    expect(judgeParticle(t, {'h2': 4, 'o2': 2, 'h2o': 4}).ok, isFalse);
    expect(judgeParticle(t, {'h2': 2, 'o2': 0, 'h2o': 2}).ok, isFalse);
  });

  test('水通电：氢气与氧气体积比须为 2∶1，各放 1 格或缺一种都不通过', () {
    final t = _byId('particle-u04-water-ratio');
    expect(judgeParticle(t, {'h2': 2, 'o2': 1}).ok, isTrue);
    expect(judgeParticle(t, {'h2': 4, 'o2': 2}).ok, isTrue);
    expect(judgeParticle(t, {'h2': 1, 'o2': 1}).ok, isFalse);
    expect(judgeParticle(t, {'h2': 1, 'o2': 2}).ok, isFalse);
    expect(judgeParticle(t, {'h2': 2, 'o2': 0}).ok, isFalse);
  });

  test('个数：CO2 需要 1 个 C、2 个 O，失败规则只列出未满足的', () {
    final t = parseParticleTasks(_co2Raw).single;
    expect(judgeParticle(t, {'c': 1, 'o': 2}).ok, isTrue);
    final r = judgeParticle(t, {'c': 1, 'o': 1});
    expect(r.failedRules, hasLength(1));
  });

  test('解析：坏数据抛 FormatException', () {
    expect(() => parseParticleTasks('x'), throwsFormatException);
    expect(() => parseParticleTasks('{}'), throwsFormatException);
    const bad =
        '{"tasks":[{"id":"a","knowledgePointId":"k","title":"t","explain":"e",'
        '"particles":[{"id":"p","label":"P"}],'
        '"rules":[{"type":"count_equals","hint":"h","args":{"particle":"zz","count":1}}]}]}';
    expect(() => parseParticleTasks(bad), throwsFormatException);
    const unknown =
        '{"tasks":[{"id":"a","knowledgePointId":"k","title":"t","explain":"e",'
        '"particles":[{"id":"p","label":"P"}],'
        '"rules":[{"type":"foo","hint":"h"}]}]}';
    expect(() => parseParticleTasks(unknown), throwsFormatException);
  });

  test('只换数据：另一方程式（CH4 燃烧）同一代码可配平', () {
    const raw =
        '{"tasks":[{"id":"fx","knowledgePointId":"k","title":"t","explain":"e",'
        '"particles":[{"id":"ch4","label":"CH4","atoms":{"C":1,"H":4}},'
        '{"id":"o2","label":"O2","atoms":{"O":2}},'
        '{"id":"co2","label":"CO2","atoms":{"C":1,"O":2}},'
        '{"id":"h2o","label":"H2O","atoms":{"H":2,"O":1}}],'
        '"rules":[{"type":"balanced","hint":"h","args":{"left":["ch4","o2"],'
        '"right":["co2","h2o"]}}]}]}';
    final t = parseParticleTasks(raw).single;
    expect(
      judgeParticle(t, {'ch4': 1, 'o2': 2, 'co2': 1, 'h2o': 2}).ok,
      isTrue,
    );
    expect(
      judgeParticle(t, {'ch4': 1, 'o2': 1, 'co2': 1, 'h2o': 2}).ok,
      isFalse,
    );
  });
}
