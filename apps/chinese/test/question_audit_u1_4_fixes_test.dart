import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-164：语文 unit1–4 题目核对「确认错误」修复的数据回归
/// （依据 docs/planning/question-audit-2026-12-25/，第二轮结论为准）。
dynamic _json(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync());

Map<String, dynamic> _byId(dynamic root, String id) {
  Map<String, dynamic>? found;
  void walk(dynamic o) {
    if (o is Map<String, dynamic>) {
      if (o['id'] == id) found = o;
      o.values.forEach(walk);
    } else if (o is List) {
      o.forEach(walk);
    }
  }

  walk(root);
  expect(found, isNotNull, reason: '找不到题 $id');
  return found!;
}

String _answer(Map<String, dynamic> q) =>
    (q['options'] as List)[q['answerIndex'] as int] as String;

void main() {
  test('sfx21：空位在「官员」的官字上，答案官', () {
    final q = _byId(_json('chinese-unit3.json'), 'sfx21');
    expect(q['sentence'], contains('政府___员'));
    expect(_answer(q), '官');
  });

  test('tr14：「可怜」成词，答案怜', () {
    final q = _byId(_json('chinese-unit4.json'), 'tr14');
    expect(q['sentence'], contains('可___'));
    expect(_answer(q), '怜');
  });

  test('假（第 2 课）读 jià：c-jia 与 cl2a1', () {
    expect(_byId(_json('chinese-unit1.json'), 'c-jia')['pinyin'], 'jià');
    final pairs = _byId(_json('chinese-g3a-textbook-point-items.json'), 'cl2a1')['pairs'] as List;
    expect(pairs.firstWhere((p) => p[0] == '假')[1], 'jià');
  });

  test('第二个正确的选项已换掉：sfx10、sfw41、sfw34、sfw39、tr25', () {
    final u1 = _json('chinese-unit1.json');
    final u2 = _json('chinese-unit2.json');
    expect((_byId(u2, 'sfx10')['options'] as List), isNot(contains('沾')));
    expect((_byId(u2, 'tr25')['options'] as List), isNot(contains('悄悄')));
    expect((_byId(u2, 'tr25')['options'] as List), isNot(contains('默默')));
    final s41 = _byId(u1, 'sfw41');
    expect(s41['options'], isNot(contains('落下')));
    expect(_answer(s41), '晃动');
    expect(_byId(u1, 'sfw34')['sentence'], contains('砌'));
    expect(_byId(u1, 'sfw39')['sentence'], contains('摇篮'));
  });

  test('找茬 spot-u1-4 / spot-u4-2：正确字在选项里、选项不含原错字，错字下标对得上，单错点', () {
    final root = _json('chinese-g3a-spot-items.json') as Map<String, dynamic>;
    for (final id in ['spot-u1-4', 'spot-u4-2']) {
      final p = _byId(root, id);
      final text = p['text'] as String;
      final errors = p['errors'] as List;
      expect(errors.length, 1, reason: id);
      final e = errors.single as Map<String, dynamic>;
      expect(text[e['at'] as int], e['wrong'], reason: id);
      expect(e['options'], contains(e['right']), reason: id);
      expect(e['options'], isNot(contains(e['wrong'])), reason: '$id 选项里不放原错字（CH-243）');
      expect((e['options'] as List).first, isNot(e['right']), reason: '$id 正确字不放第 1 位');
    }
    expect(jsonEncode(root), isNot(contains('涌跃')));
    expect(jsonEncode(root), isNot(contains('勇跃')));
  });

  test('咽（第 12 课）读 yàn：match、连线、字卡一致，组词不再用咽喉', () {
    expect(_byId(_json('chinese-unit4.json'), 'cz12-咽')['pinyin'], 'yàn');
    final pairs = _byId(_json('chinese-g3a-textbook-point-items.json'), 'cl12a1')['pairs'] as List;
    expect(pairs.firstWhere((p) => p[0] == '咽')[1], 'yàn');
    final learn = jsonEncode(_json('chinese-learn-unit4.json'));
    expect(learn, isNot(contains('咽喉')));
    expect(learn, contains('"咽":{"pinyin":"yàn"'));
  });

  test('吗（第 10 课）组词用「干吗」，不再用「好吗」', () {
    final learn = jsonEncode(_json('chinese-learn-unit3.json'));
    expect(learn, isNot(contains('好吗')));
    expect(learn, contains('干吗'));
  });

  test('措辞类：受罚/晴朗/圣洁/回答/答应/咽下/诱惑/来不及/追及/吨', () {
    expect(_byId(_json('chinese-unit1.json'), 'sfx9')['sentence'], contains('受___'));
    expect(_byId(_json('chinese-unit2.json'), 'tr37')['sentence'], contains('晴___'));
    expect(_byId(_json('chinese-unit3.json'), 'tr27')['sentence'], isNot(contains('洁白___洁')));
    final u4 = _json('chinese-unit4.json');
    expect(_byId(u4, 'sfx34')['sentence'], contains('回___'));
    expect(_byId(u4, 'sfx36')['sentence'], contains('答___'));
    expect(_byId(u4, 'sfx18')['sentence'], contains('慢慢___下去'));
    expect(_byId(u4, 'sfx22')['sentence'], contains('___惑'));
    expect(_byId(u4, 'sfx14')['sentence'], contains('来不___'));
    expect(_byId(u4, 'tr18')['sentence'], contains('追___'));
    expect(_byId(u4, 'sfx12')['options'], isNot(contains('呑')));
    expect(_byId(u4, 'sfw40')['sentence'], startsWith('鸟妈妈'));
    final tp = _json('chinese-g3a-textbook-point-items.json');
    expect(_byId(tp, 'sc5')['q'], startsWith('先到的同学'));
    expect(_byId(tp, 'sc6')['q'], contains('疲____'));
  });

  test('第三批：sfx31/sfx4/sfx5 改句、sc1–sc6 形近干扰项、接龙解析与学页措辞', () {
    final u4 = _json('chinese-unit4.json');
    expect(_byId(u4, 'sfx31')['sentence'], contains('只剩下很___'));
    expect(_byId(u4, 'sfx4')['sentence'], contains('讲规___'));
    expect(_answer(_byId(u4, 'sfx4')), '矩');
    expect(_byId(u4, 'sfx5')['sentence'], contains('小___头'));
    expect(_answer(_byId(u4, 'sfx5')), '丫');
    final tp = _json('chinese-g3a-textbook-point-items.json');
    const wrong = {
      'sc1': '伸', 'sc2': '界', 'sc3': '棕', 'sc4': '指', 'sc5': '站', 'sc6': '泛',
    };
    wrong.forEach((id, w) {
      final q = _byId(tp, id);
      // CH-207：答案位置已打乱，只核对选项含形近干扰字与答案，不再限定位置。
      expect(q['options'], contains(w), reason: id);
      expect(q['options'], contains(q['answer']), reason: id);
      expect(q['answer'], isNot(w), reason: id);
    });
    for (final n in [1, 2, 3, 4]) {
      final raw = File('assets/tongbian/g3a/chinese-unit$n-wordchain-items.json')
          .readAsStringSync();
      expect(raw.contains('」都含有「'), isFalse, reason: 'unit$n 接龙解析');
    }
    for (final n in [1, 2]) {
      final raw = File('assets/tongbian/g3a/chinese-learn-unit$n.json').readAsStringSync();
      for (final bad in ['雨天的字常和水有关', '说说哪些字的样子很像', '和天气有什么关系', '亮闪闪的东西有关']) {
        expect(raw.contains(bad), isFalse, reason: bad);
      }
    }
  });

  test('第四批：糊/葫/凌释义、L6 文案、spot-u1-1 干扰项不含清', () {
    String raw(String f) => File('assets/tongbian/g3a/$f').readAsStringSync();
    expect(raw('chinese-learn-unit1.json'), contains('不清楚、不明白（糊涂、模糊）'));
    expect(raw('chinese-learn-unit4.json'), isNot(contains('葫芦的第一个字')));
    expect(raw('chinese-learn-unit2.json'), contains('冰；也指杂乱（凌乱）'));
    expect(raw('chinese-learn-unit2.json'), contains('水果、植物、天气'));
    final spot = _json('chinese-g3a-spot-items.json');
    final u1 = (spot['units'] as List).first['items'] as List;
    final it = u1.firstWhere((e) => e['id'] == 'spot-u1-1');
    expect(jsonEncode(it['errors']), isNot(contains('清')));
  });

  test('第五批：第 12 课识字表「吞」有字卡，读 tūn', () {
    final l12 = (_json('chinese-learn-unit4.json')['lessons'] as List)
        .firstWhere((l) => l['lesson'] == 12);
    final c = (l12['charCards'] as Map<String, dynamic>)['吞'];
    expect(c, isNotNull);
    expect(c['pinyin'], 'tūn');
    expect(c['words'], contains('吞咽'));
  });

  test('B4：U1 tr17 换为第 1 课词语表词（山坡），不再用第 6 课的炎热', () {
    final q = _byId(_json('chinese-unit1.json'), 'tr17');
    expect(q['sentence'], contains('山顶'));
    expect(_answer(q), '山坡');
    expect(q['options'], isNot(contains('炎热')));
  });

  test('第七批：U4 sfx45 绍兴、U2 sfw56 已删；U3/U4 sfx17 换教材词', () {
    expect(jsonEncode(_json('chinese-unit2.json')), isNot(contains('"id":"sfw56"')));
    expect(jsonEncode(_json('chinese-unit4.json')), isNot(contains('绍兴')));
    final a = _byId(_json('chinese-unit3.json'), 'sfx17');
    expect(a['sentence'], contains('包___'));
    expect(_answer(a), '括');
    final b = _byId(_json('chinese-unit4.json'), 'sfx17');
    expect(b['sentence'], contains('细___慢咽'));
    expect(_answer(b), '嚼');
  });

  test('第八批：接龙 u1.i201 换「古老→老师」，i203 去掉汽笛改第 2 课，u3.i303 已删', () {
    String raw(String f) => File('assets/tongbian/g3a/$f').readAsStringSync();
    final u1 = raw('chinese-unit1-wordchain-items.json');
    expect(u1, isNot(contains('汽笛')));
    expect(u1, isNot(contains('炎热')));
    expect(u1, contains('古老'));
    expect(raw('chinese-unit3-wordchain-items.json'),
        isNot(contains('chinese.g3a.u03.i303')));
  });
  test('B2：U1–U4 找茬正确字取自本单元字表示例，单错点、下标对得上、正确字不在第 1 位', () {
    final root = _json('chinese-g3a-spot-items.json') as Map<String, dynamic>;
    const right = {
      'spot-u1-1': '洁', 'spot-u1-2': '球', 'spot-u1-3': '招', 'spot-u1-4': '粗',
      'spot-u1-5': '急', 'spot-u2-1': '枫', 'spot-u2-2': '落', 'spot-u2-3': '邮',
      'spot-u2-4': '珠', 'spot-u2-5': '凉', 'spot-u3-1': '漂', 'spot-u3-2': '准',
      'spot-u3-3': '晒', 'spot-u3-4': '暴', 'spot-u3-5': '爬', 'spot-u4-1': '救',
      'spot-u4-2': '怜', 'spot-u4-3': '管', 'spot-u4-4': '刚', 'spot-u4-5': '胃',
    };
    for (final en in right.entries) {
      final p = _byId(root, en.key);
      final errors = p['errors'] as List;
      expect(errors.length, 1, reason: en.key);
      final e = errors.single as Map<String, dynamic>;
      expect(e['right'], en.value, reason: en.key);
      expect((p['text'] as String)[e['at'] as int], e['wrong'], reason: en.key);
      expect(e['options'], contains(e['right']), reason: en.key);
      expect((e['options'] as List).first, isNot(e['right']), reason: en.key);
    }
  });

  test('B6：U1–U4 无词条课的词语卡头改「字卡组词」，L4 庭院换家庭', () {
    String raw(int u) =>
        File('assets/tongbian/g3a/chinese-learn-unit$u.json').readAsStringSync();
    String w(String s) => '词语卡（字卡组词，本课词语表没有词条）：$s';
    expect(raw(1), contains(w('朗诵、例子、糊涂、详细、挨着')));
    expect(raw(2), contains(w('家庭、寒冷、深浅、落叶')));
    expect(raw(2), contains(w('抖动、振翅、吟唱、辽阔')));
    expect(raw(3), contains(w('谈话、庆典、路途、坚持')));
    expect(raw(3), contains(w('陌生、讨厌、访问、委屈')));
    expect(raw(4), contains(w('宣布、恐怕、纪律、聚会')));
    expect(raw(2), isNot(contains('庭院')));
  });

  test('B8：U3 园地字统一标第 8 课，U4 园地字与 sfx43–49 标第 12 课', () {
    final u3 = _json('chinese-unit3.json');
    for (final c in '恒圣萌妥轴阁培厘'.split('')) {
      expect(_byId(u3, 'cz10-$c')['lesson'], 8, reason: c);
    }
    final u4 = _json('chinese-unit4.json');
    for (final c in '申介绍宗旨占乏'.split('')) {
      expect(_byId(u4, 'cz13-$c')['lesson'], 12, reason: c);
    }
    for (final id in ['sfx43', 'sfx44', 'sfx46', 'sfx47', 'sfx48', 'sfx49']) {
      expect(_byId(u4, id)['lesson'], 12, reason: id);
    }
  });

  test('B1/B7：L12 学页小检查不再考咬的偏旁，改课后题', () {
    final raw = File('assets/tongbian/g3a/chinese-learn-unit4.json')
        .readAsStringSync();
    expect(raw, isNot(contains('「咬」是什么偏旁')));
    expect(raw, isNot(contains('咬、咽都是口字旁')));
    expect(raw, isNot(contains('口字旁的字，多和嘴巴、声音有关')));
    expect(raw, contains('从哪里看出青头和红头是非常要好的朋友'));
  });

  test('sfx23：考第 10 课新学读音 má（干吗），答案吗且不在第 1 位', () {
    final q = _byId(_json('chinese-unit3.json'), 'sfx23');
    expect(q['sentence'], contains('你___要这样做'));
    expect(_answer(q), '吗');
    expect(q['answerIndex'], isNot(0));
  });
}
