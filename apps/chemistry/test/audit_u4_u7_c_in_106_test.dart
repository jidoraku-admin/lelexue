import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lesson_question_loader.dart';

/// C-IN-106：第二轮核对结论（T3、T14、T20）第 4–6 单元逐题改后防回归。
void main() {
  final all = parseLessonQuestions(
    File('assets/rj/g9a/data/chemistry_lesson_questions.json')
        .readAsStringSync(),
  ).values.expand((e) => e);
  dynamic q(String id) => all.firstWhere((e) => e.id == id);

  test('T3：教材 P111 是铜粉不是铜丝', () {
    expect((q('lq-u05-l1-c46-01').prompt as String).contains('铜粉'), isTrue);
    for (final f in [
      'chemistry_unit5_experiments.json',
      'chemistry_phenomena.json',
    ]) {
      expect(File('assets/rj/g9a/data/$f').readAsStringSync().contains('铜丝'),
          isFalse,
          reason: f);
    }
  });

  test('T14：菜窖灯火实验教材无，改问二氧化碳不能供给呼吸', () {
    final a = q('lq-u06-l2-c50-04');
    expect((a.prompt as String).contains('菜窖'), isFalse);
    expect(a.options[a.answerIndex], contains('通风'));
  });

  test('T20：lq-u04-l2-06 不再标电解水产生的', () {
    expect((q('lq-u04-l2-06').prompt as String).contains('电解水'), isFalse);
  });

  test('T10b/T10c/T19：木桩防腐、CO 密度、有机物说法已去掉', () {
    const d = 'assets/rj/g9a/data/';
    final ps = File('${d}chemistry_pour_sort.json').readAsStringSync();
    expect(ps.contains('木桩'), isFalse);
    expect(ps.contains('密度比空气略小'), isFalse);
    expect(ps.contains('把二氧化碳和水转化为有机物'), isFalse);
    final fw = File('${d}chemistry_fragment_words.json').readAsStringSync();
    expect(fw.contains('转化为有机物'), isFalse);
    final ps47 =
        File('${d}chemistry_pour_sort_u4_7.json').readAsStringSync();
    expect(ps.contains('合成有机物'), isFalse);
    expect(ps47.contains('转变成有机物'), isFalse);
    expect(ps47.contains('把有机物氧化'), isFalse);
  });

  test('O4：电解水题与学页、图鉴不再出现「电解质」', () {
    for (final f in [
      'assets/rj/g9a/data/chemistry_lesson_questions.json',
      'assets/rj/g9a/learn/unit04.json',
      'assets/rj/g9a/growth/codex-pages.json',
    ]) {
      expect(File(f).readAsStringSync().contains('电解质'), isFalse, reason: f);
    }
  });

  test('T9b/O8/O9：能量变化倒水分类只留教材例子，k005-b 整关删除', () {
    final s =
        File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync();
    expect(s.contains('ps-u07-k005-b'), isFalse);
    for (final w in [
      '干电池给手电筒',
      '铅酸蓄电池',
      '煅烧石灰石',
      '化学能变电能',
      '氢氧燃料电池',
      '纽扣电池',
    ]) {
      expect(s.contains(w), isFalse, reason: w);
    }
    // C-IN-191：ps-u07-k005 是纯词条归类，已并掉；能量变化的 3★ 关保留在补充文件里。
  });

  test('T6：学页、讲解、倒水分类不再出现教材没有的小卵石/石英砂/蓬松棉', () {
    for (final f in [
      'assets/rj/g9a/learn/unit04.json',
      'assets/rj/g9a/learn/explain_scripts.json',
      'assets/rj/g9a/data/chemistry_pour_sort_u4_7.json',
    ]) {
      final s = File(f).readAsStringSync();
      for (final w in ['小卵石', '石英砂', '蓬松棉']) {
        expect(s.contains(w), isFalse, reason: '$f $w');
      }
    }
  });

  test('T16：供氧器设计目标按 P126 写，不再写「安全、稳定、可控」', () {
    for (final f in [
      'assets/rj/g9a/learn/unit05.json',
      'assets/rj/g9a/growth/codex-pages.json',
    ]) {
      expect(File(f).readAsStringSync().contains('稳定、可控'), isFalse,
          reason: f);
    }
    expect(
        File('assets/rj/g9a/learn/unit05.json')
            .readAsStringSync()
            .contains('携带方便、操作简单、安全可靠、成本较低'),
        isTrue);
  });

  test('O1：lq-u04-l2-30 不再考电解水体积比，改考负极产生氢气', () {
    final x = q('lq-u04-l2-30');
    expect((x.prompt as String).contains('体积'), isFalse);
    expect(x.options[x.answerIndex], '氢气');
  });

  test('T1b：自来水「消毒」不写加氯/氯气，也不写消毒是化学变化（教材 P86 只写投药消毒）', () {
    for (final f in [
      'chemistry_fragment_words.json',
      'chemistry_triple_match.json',
    ]) {
      final t = File('assets/rj/g9a/data/$f').readAsStringSync();
      expect(t.contains('氯气等消毒剂'), isFalse, reason: f);
      expect(t.contains('消毒会杀死'), isFalse, reason: f);
      expect(t.contains('消毒会杀死细菌，是化学变化'), isFalse, reason: f);
    }
  });
}
