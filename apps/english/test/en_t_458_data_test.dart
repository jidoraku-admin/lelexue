import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

dynamic _find(dynamic n, String expId) {
  if (n is Map) {
    if (n['expId'] == expId) return n;
    for (final v in n.values) {
      final r = _find(v, expId);
      if (r != null) return r;
    }
  } else if (n is List) {
    for (final v in n) {
      final r = _find(v, expId);
      if (r != null) return r;
    }
  }
  return null;
}

// EN-T-458：U4–6 题目核对修复的数据防回归。
void main() {
  test('match_clear 每单元词对数不少于格数的一半（U5 曾只有 7 对打不开）', () {
    final d = jsonDecode(
      File('assets/data/pep/match_clear.json').readAsStringSync(),
    ) as Map;
    for (final e in (d['units'] as Map).entries) {
      final u = e.value as Map;
      final g = u['grid'] as List;
      final n = (g[0] as int) * (g[1] as int) ~/ 2;
      expect((u['pairs'] as List).length >= n, isTrue, reason: e.key);
    }
  });

  test(
    'U4–6 chant 误标：ch016/ch013/ch022 题干不再写 chant（问答在 Let\'s talk/learn）',
    () {
      Map q(String f, String id) {
        final d = jsonDecode(
          File('assets/data/pep/question_bank/$f.json').readAsStringSync(),
        ) as Map;
        return (d['questions'] as List).cast<Map>().firstWhere(
          (q) => q['id'] == id,
        );
      }

      for (final e in {
        'unit4_choose': 'english.g3.pep.u04.ch016',
        'unit5_choose': 'english.g3.pep.u05.ch013',
        'unit6_choose': 'english.g3.pep.u06.ch022',
      }.entries) {
        expect(
          (q(e.key, e.value)['stem'] as Map)['text'],
          isNot(contains('chant')),
        );
      }
      final o5 =
          (q('unit5_choose', 'english.g3.pep.u05.ch013')['options'] as List)
              .map((o) => (o as Map)['text'])
              .toList();
      expect(o5, ["It's green.", "I'm green.", 'Yes, I do.']);
    },
  );

  test('U6 jp007 答案是 Chen Jie，对话里没有 Sarah', () {
    final d = jsonDecode(
      File('assets/data/pep/question_bank/unit6_judge_passage.json')
          .readAsStringSync(),
    ) as Map;
    final q = (d['questions'] as List).cast<Map>().firstWhere(
      (q) => q['id'] == 'english.g3.pep.u06.jp007',
    );
    final opts = (q['options'] as List).map((o) => (o as Map)['text']).toList();
    final idx = (q['answer'] as Map)['index'] as int;
    expect(opts[idx], 'Chen Jie');
    expect(opts.contains('Sarah'), isFalse);
    expect(jsonEncode(q['explanation']).contains('Sarah'), isFalse);
  });

  // 第二批：jp006 / jp002 / ch023 / tr002 / lc016
  Map qq(String f, String id) {
    final d = jsonDecode(
      File('assets/data/pep/question_bank/$f.json').readAsStringSync(),
    ) as Map;
    return (d['questions'] as List).cast<Map>().firstWhere(
      (q) => q['id'] == id,
    );
  }

  String txt(Object? m) => (m as Map)['text'] as String;

  test('U6 jp006 题干问 Sarah（对话里没有 Chen Jie）', () {
    final t = txt(
      qq('unit6_judge_passage', 'english.g3.pep.u06.jp006')['stem'],
    );
    expect(t.contains('Chen Jie'), isFalse);
    expect(t.contains('Sarah 数到了几'), isTrue);
  });

  test('U5 jp002 解析说话人是 Chen Jie 且无双标点', () {
    final e = txt(
      qq('unit5_judge_passage', 'english.g3.pep.u05.jp002')['explanation'],
    );
    expect(e.contains('Chen Jie'), isTrue);
    expect(e.contains('.。'), isFalse);
  });

  test('U4 ch023 解析不再引用不存在的句子', () {
    final e = txt(
      qq('unit4_choose', 'english.g3.pep.u04.ch023')['explanation'],
    );
    expect(e.contains('Plants can give us many things'), isFalse);
  });

  test("U6 tr002 接受 I'm eight.", () {
    final a =
        (qq('unit6_transform', 'english.g3.pep.u06.tr002')['answer']
                as Map)['accepted']
            as List;
    expect(a, containsAll(["I'm eight.", 'I am eight.']));
  });

  test('U6 lc016 干扰项与「谁在说」同类', () {
    final o =
        (qq('unit6_listen_choose', 'english.g3.pep.u06.lc016')['options']
                as List)
            .map(txt)
            .toList();
    expect(o, ['店员', '老师', '同学']);
  });

  test('U5/U6 Project 与 Self-check 题按 p58–59、p70–71 改写，不再画星/蜡烛数年龄', () {
    String bank(String f) =>
        File('assets/data/pep/question_bank/$f.json').readAsStringSync();
    String learn(String f) =>
        File('assets/learn/pep/$f.json').readAsStringSync();
    for (final s in [
      bank('unit5_choose'),
      bank('unit6_choose'),
      learn('unit5'),
      learn('unit6'),
    ]) {
      expect(s, isNot(contains('画星')));
      expect(s, isNot(contains('画颗星')));
      expect(s, isNot(contains('翻翻')));
      expect(s, isNot(contains('蜡烛')));
    }
  });

  test('U5/U6 重复题已去重（U5 cd009 并入 cd001、U6 lc009/lc012 改成不同音频；U6 cd006 不再与 ch003 同题）', () {
    Map<String, dynamic> load(String f) => jsonDecode(
      File('assets/data/pep/question_bank/$f.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    List<String> ids(String f) => [
      for (final q in load(f)['questions'] as List) q['id'] as String,
    ];
    // 同音频同形式的重复题不再并存：U6 听选音频不重复，U5 填对话题干不重复。
    List<String> keys(String f, String Function(Map<String, dynamic>) k) => [
      for (final q in load(f)['questions'] as List)
        k(q as Map<String, dynamic>),
    ];
    final audios = keys(
      'unit6_listen_choose',
      (q) => q['stem']['audio'] as String,
    );
    expect(audios.where((a) => a == 'How many apples?').length, 1);
    expect(audios.where((a) => a == 'One, two, three.').length, 1);
    final stems = keys(
      'unit5_complete_dialogue',
      (q) => q['stem']['text'] as String,
    );
    expect(stems.toSet().length, stems.length);
    expect(ids('unit5_complete_dialogue').length, 7);
    final cd6 = (load('unit6_complete_dialogue')['questions'] as List)
        .firstWhere((q) => (q['id'] as String).endsWith('cd006'));
    expect(cd6['stem']['text'], contains('Five, six'));
    expect(
      (cd6['options'] as List)[cd6['answer']['index'] as int]['text'],
      'seven',
    );
  });

  test('U4 tr004 收全 air/water/sun 六种顺序；U6 old/year 释义不再共享「岁」', () {
    final t = jsonDecode(
      File('assets/data/pep/question_bank/unit4_transform.json')
          .readAsStringSync(),
    ) as Map;
    final q = (t['questions'] as List).cast<Map>().firstWhere(
      (q) => (q['stem'] as Map)['text'].toString().contains('plants、need'),
    );
    expect(((q['answer'] as Map)['accepted'] as List).toSet().length, 6);
    final w = jsonDecode(
      File('assets/data/pep/unit6.json').readAsStringSync(),
    ) as Map;
    final words = (w['words'] as List).cast<Map>();
    expect(words.firstWhere((x) => x['en'] == 'old')['zh'], '……岁');
    expect(words.firstWhere((x) => x['en'] == 'year')['zh'], '年');
  });

  test('U5 cd003/cd010 按 p55 问 What colours do you like?，不再用「too」教材外句型', () {
    final d = jsonDecode(
      File('assets/data/pep/question_bank/unit5_complete_dialogue.json')
          .readAsStringSync(),
    ) as Map;
    for (final s in ['cd003', 'cd010']) {
      final q = (d['questions'] as List).cast<Map>().firstWhere(
        (q) => (q['id'] as String).endsWith(s),
      );
      expect((q['stem'] as Map)['text'], contains('What colours do you like?'));
      final o = (q['options'] as List).cast<Map>();
      expect(
        o[(q['answer'] as Map)['index'] as int]['text'],
        s == 'cd003' ? 'like' : 'I like purple and brown.',
      );
      expect(jsonEncode(q), isNot(contains('too')));
    }
  });

  test('U4–6 题目 lesson 标注按教材页（第二轮 B2-15）', () {
    int lesson(int u, int n) {
      final d = jsonDecode(
        File('assets/data/pep/question_bank/unit${u}_choose.json')
            .readAsStringSync(),
      ) as Map;
      final id = 'english.g3.pep.u0$u.ch${n.toString().padLeft(3, '0')}';
      return (d['questions'] as List).cast<Map>().firstWhere(
            (q) => q['id'] == id,
          )['lesson']
          as int;
    }

    for (final n in [16, 17]) {
      expect(lesson(4, n), 1);
    }
    for (final n in [13, 14, 19, 20, 21]) {
      expect(lesson(5, n), 1);
    }
    for (var n = 35; n <= 42; n++) {
      expect(lesson(6, n), 2);
    }
  });

  test('附录 5 e4「Do you like ___?」归 Unit 4（教材 p40）', () {
    final t = jsonDecode(
        File('assets/learn/pep/appendix.json').readAsStringSync());
    final e4 = _find(t, 'e4');
    expect(e4, isNotNull);
    expect(e4['unit'], 'Unit 4');
    expect(e4['pattern'], 'Do you like ___?');
  });

  test('U5 ch014 干扰项不含 U6 句型 How old are you?', () {
    final t = File('assets/data/pep/question_bank/unit5_choose.json')
        .readAsStringSync();
    expect(t.contains('How old are you?'), isFalse);
  });

  test('orange 释义按教材 p52/附录 3 是「橙红色」', () {
    for (final f in ['unit5.json', 'match_clear.json', 'cards/unit5.json']) {
      final t = File('assets/data/pep/$f').readAsStringSync();
      expect(t.contains('"zh": "橙色"'), isFalse, reason: f);
      expect(t.contains('"zh": "橙红色"'), isTrue, reason: f);
    }
  });

  test('U5 题库与学页里 orange 的释义不再写「橙色」（教材 p52：橙红色）', () {
    for (final f in [
      'assets/data/pep/question_bank/unit5_choose.json',
      'assets/data/pep/question_bank/unit5_listen_choose.json',
      'assets/data/pep/question_bank/unit5_judge_passage.json',
      'assets/learn/pep/unit5.json',
    ]) {
      final t = File(f).readAsStringSync();
      expect(t.contains('orange 是橙色'), isFalse, reason: f);
      expect(t.contains('orange（橙色）'), isFalse, reason: f);
      expect(t.contains('"text": "橙色"'), isFalse, reason: f);
    }
  });
}
