import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-459：第二轮结论（resolution-english A2 第 1～3 条）防回归。
void main() {
  Map<String, dynamic> q(String unit, String id) {
    final bank = jsonDecode(File(
      'assets/data/pep/question_bank/${unit}_choose.json',
    ).readAsStringSync()) as Map<String, dynamic>;
    return (bank['questions'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((e) => e['id'] == id);
  }

  String stem(Map<String, dynamic> m) => (m['stem'] as Map)['text'] as String;

  test('U4 ch016 / U6 ch022 题干不再说 chant 里问答', () {
    expect(stem(q('unit4', 'english.g3.pep.u04.ch016')),
        isNot(contains('chant')));
    final s = stem(q('unit6', 'english.g3.pep.u06.ch022'));
    expect(s, isNot(contains('chant')));
    expect(s, contains("Let's talk"));
  });

  test("U5 ch013 改为 Let's talk 与 It's green.，不再出现黑板", () {
    final m = q('unit5', 'english.g3.pep.u05.ch013');
    expect(stem(m), isNot(contains('黑板')));
    expect(stem(m), contains("Let's talk"));
    final opts = (m['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(opts[(m['answer'] as Map)['index'] as int], "It's green.");
  });

  test('U4 纸花园 Project / Self-check（ch018–ch021）按 p47 改写，不再画星', () {
    final bank = File('assets/data/pep/question_bank/unit4_choose.json')
        .readAsStringSync();
    final learn = File('assets/learn/pep/unit4.json').readAsStringSync();
    for (final s in [bank, learn]) {
      expect(s, isNot(contains('paper garden')));
      expect(s, isNot(contains('画星')));
      expect(s, isNot(contains('画颗星')));
    }
    final m = q('unit4', 'english.g3.pep.u04.ch018');
    final opts = (m['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(opts[(m['answer'] as Map)['index'] as int], contains('sun'));
    final k = q('unit4', 'english.g3.pep.u04.ch021');
    final ko = (k['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(ko[(k['answer'] as Map)['index'] as int], contains('植物'));
  });

  test('学页 u4-c、u5-c 不再把问答说成 chant', () {
    final u4 = File('assets/learn/pep/unit4.json').readAsStringSync();
    final u5 = File('assets/learn/pep/unit5.json').readAsStringSync();
    expect(u4, isNot(contains('chant 里反复问答水果')));
    expect(u5, isNot(contains('chant 里一边指颜色')));
  });

  test('U1–U3 Self-check（T2）不再画星，改小怪物表情自评', () {
    for (final u in ['1', '2', '3']) {
      final learn = File('assets/learn/pep/unit$u.json').readAsStringSync();
      expect(learn, isNot(contains('画星')));
      expect(learn, isNot(contains('画颗星')));
      expect(learn, contains('小怪物表情'));
    }
    for (final u in ['unit1', 'unit3']) {
      final bank = File('assets/data/pep/question_bank/${u}_choose.json')
          .readAsStringSync();
      expect(bank, isNot(contains('画星')));
      expect(bank, contains('小怪物表情'));
    }
  });

  test('U5 颜色书 Project/Self-check（A2 第5条）按课本 p58–59 改', () {
    final m = q('unit5', 'english.g3.pep.u05.ch022');
    expect(((m['options'] as List).first as Map)['text'], contains('颜色标签'));
    final k = q('unit5', 'english.g3.pep.u05.ch024');
    expect(((k['options'] as List).first as Map)['text'], contains('喜欢的颜色'));
    final learn = File('assets/learn/pep/unit5.json').readAsStringSync();
    final bank = File('assets/data/pep/question_bank/unit5_choose.json')
        .readAsStringSync();
    for (final s in [learn, bank]) {
      expect(s, isNot(contains('画星')));
      expect(s, isNot(contains('画颗星')));
      expect(s, isNot(contains('翻翻书')));
    }
    expect(learn, contains('This is my book. I like yellow, red and blue.'));
  });

  test('U6 生日卡 Project/Self-check（A2 第6条）按课本 p70–71 改', () {
    final a = q('unit6', 'english.g3.pep.u06.ch024');
    expect(((a['options'] as List).first as Map)['text'], '卡上的数字');
    final b = q('unit6', 'english.g3.pep.u06.ch025');
    expect(((b['options'] as List).first as Map)['text'], 'Thanks!');
    final learn = File('assets/learn/pep/unit6.json').readAsStringSync();
    final bank = File('assets/data/pep/question_bank/unit6_choose.json')
        .readAsStringSync();
    for (final s in [learn, bank]) {
      expect(s, isNot(contains('画星')));
      expect(s, isNot(contains('画颗星')));
      expect(s, isNot(contains('蜡烛')));
    }
    expect(learn, contains('小怪物表情'));
  });

  test('U1 导图中心是 Make friends（T1）、U2 家庭树 me 在最下排（T3）', () {
    final a = q('unit1', 'english.g3.pep.u01.ch019');
    final ao = (a['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(ao[(a['answer'] as Map)['index'] as int], 'Make friends');
    final u1 = File('assets/learn/pep/unit1.json').readAsStringSync();
    expect(u1, contains('中间写 Make friends'));
    expect(u1, isNot(contains('中间写 friend，')));

    final b = q('unit2', 'english.g3.pep.u02.ch015');
    final bo = (b['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(bo[(b['answer'] as Map)['index'] as int], '最下面一排');
    final u2 = File('assets/learn/pep/unit2.json').readAsStringSync();
    expect(u2, isNot(contains('中间画自己')));
    expect(u2, contains('最下面一排是 me'));
  });
}
