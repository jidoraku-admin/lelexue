// MA-134：unit01–04 题目核对「确认错」修复的数据防回归（依据 question-audit-2026-12-25）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/tools/tool_pages.dart';

const _dir = 'assets/pep/g3a/';

Map<String, dynamic> _item(String file, String id) {
  final json = jsonDecode(
    File('$_dir/data/$file').readAsStringSync(),
  ) as Map<String, dynamic>;
  return (json['items'] as List).cast<Map<String, dynamic>>().firstWhere(
    (i) => (i['id'] as String).endsWith('.$id'),
  );
}

String _all(String path) => File('$_dir/$path').readAsStringSync();

void main() {
  test('E1 u02.i033 解析与答案一致（第三个是错的）', () {
    final i = _item('math-g3-unit02-items.json', 'i033');
    expect(i['explanation']['text'], contains('第三个'));
    expect(i['explanation']['text'], isNot(contains('第一个是错的')));
  });

  test('T8b u02.i074 不再出现「每条船都坐满」的划船题', () {
    final i = _item('math-g3-unit02-items.json', 'i074');
    expect(i['stem']['text'], isNot(contains('划船')));
    expect(i['answer']['index'], 0);
  });

  test('E9 u02 应用题解析没有多余的「先分别算出两边」', () {
    expect(
      _all('data/math-g3-unit02-apply-items.json'),
      isNot(contains('先分别算出两边')),
    );
  });

  test('E4/E5 u04 应用题 a039、a031 文案', () {
    final a39 = _item('math-g3-unit04-apply-items.json', 'a039');
    expect(a39['explanation']['text'], contains('0 × 2 + 1 = 1'));
    final a31 = _item('math-g3-unit04-apply-items.json', 'a031');
    expect(a31['stem']['text'], isNot(contains('0 次中')));
  });

  test('E6 u04.i083 选项 A 只表达方案', () {
    final i = _item('math-g3-unit04-items.json', 'i083');
    expect((i['options'] as List)[0]['text'], contains('所以要 3 位'));
  });

  test('R1/R2 u04 应用题与选择题不再同题干', () {
    for (final pair in const [
      ['i049', 'a049'],
      ['i055', 'a055'],
    ]) {
      final a = _item('math-g3-unit04-items.json', pair[0]);
      final b = _item('math-g3-unit04-apply-items.json', pair[1]);
      expect(a['stem']['text'], isNot(b['stem']['text']));
    }
    final a55 = _item('math-g3-unit04-apply-items.json', 'a055');
    expect((a55['options'] as List)[1]['text'], '不对，应是 100');
  });

  test('E7 n003 题面与版面一致，不再叫「上下同侧」', () {
    final i = _item('math-g3-unit01-net-items.json', 'n003');
    expect(i['prompt'], isNot(contains('上下同侧')));
  });

  test('T1/T2/T5/T7b u03 题目按课本改过', () {
    final all =
        _all('data/math-g3-unit03-items.json') +
        _all('data/math-g3-unit03-apply-items.json');
    expect(all, isNot(contains('银行卡')));
    expect(all, isNot(contains('旧时 1 斤')));
    expect(
      _item('math-g3-unit03-items.json', 'i062')['explanation']['text'],
      isNot(contains('等量替换')),
    );
    final i85 = _item('math-g3-unit03-items.json', 'i085');
    expect(i85['stem']['text'], contains('从 0 刻度'));
    expect((i85['options'] as List)[0]['text'], '43 毫米');
    expect(i85['answer']['index'], 0);
    final i81 = _item('math-g3-unit03-items.json', 'i081');
    expect((i81['options'] as List)[0]['text'], '质量单位');
    expect(i81['answer']['index'], 0);
  });

  test('X1 pv018 不出现容量单位「升」', () {
    final s = _all('data/math-g3-unit04-place-value-items.json');
    expect(s, isNot(contains('63 升')));
  });

  test('E2/T3/T9 学页文字', () {
    final u1 = _all('learn/unit01.json') + _all('learn/explain_manifest.json');
    expect(u1, isNot(contains('看到的形状各不相同')));
    expect(_all('learn/unit01.json'), contains('3-3'));
    expect(_all('learn/unit03.json'), isNot(contains('1000 ÷ 80')));
  });

  test('E10 catalog 的 correctText 不再写「选对单位」「乘得对」「顺序排对」', () {
    final s = _all('catalog.json');
    for (final bad in ['选对单位', '乘得对', '顺序排对了']) {
      expect(s, isNot(contains(bad)));
    }
  });

  test('R3/R4 应用题改了数据，不再与选择题同题干', () {
    for (final p in const [
      [
        'math-g3-unit03-items.json',
        'i037',
        'math-g3-unit03-apply-items.json',
        'a033',
      ],
      [
        'math-g3-unit03-items.json',
        'i060',
        'math-g3-unit03-apply-items.json',
        'a043',
      ],
      [
        'math-g3-unit03-items.json',
        'i022',
        'math-g3-unit03-apply-items.json',
        'a021',
      ],
      [
        'math-g3-unit03-items.json',
        'i008',
        'math-g3-unit03-apply-items.json',
        'a007',
      ],
      [
        'math-g3-unit03-items.json',
        'i009',
        'math-g3-unit03-apply-items.json',
        'a010',
      ],
      [
        'math-g3-unit04-items.json',
        'i067',
        'math-g3-unit04-apply-items.json',
        'a067',
      ],
    ]) {
      final a = _item(p[0], p[1]);
      final b = _item(p[2], p[3]);
      expect(b['stem']['text'], isNot(a['stem']['text']), reason: p[3]);
    }
    expect(
      _item('math-g3-unit03-apply-items.json', 'a033')['explanation']['text'],
      contains('1 千米'),
    );
  });

  test('N1/N2 展开图不再有课本没有的 2-3-1、2-2-2', () {
    final json = jsonDecode(
      File('$_dir/data/math-g3-unit01-net-items.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final items = (json['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, 9);
    expect(items.any((i) => (i['id'] as String).endsWith('.n005')), isFalse);
    final n4 = _item('math-g3-unit01-net-items.json', 'n004');
    expect(n4['foldable'], false);
    expect(n4['prompt'], isNot(contains('2-3-1')));
    expect(
      _all('data/math-g3-unit01-net-items.json'),
      isNot(contains('2-2-2')),
    );
  });

  test('X2 刻度尺工具不出现小数，只写「a 厘米 b 毫米」', () {
    expect(rulerCmText(35), '3 厘米 5 毫米');
    expect(rulerCmText(40), '4 厘米');
    expect(rulerCmText(7), '7 毫米');
    expect(rulerDmText(35), '3 厘米');
    expect(rulerDmText(135), '1 分米 3 厘米');
    expect(rulerDmText(100), '1 分米');
    for (var mm = 0; mm <= 100; mm++) {
      expect(rulerCmText(mm), isNot(contains('.')));
      expect(rulerDmText(mm), isNot(contains('.')));
    }
  });

  test('X4 unit02 凑数框选不再有一二年级的凑十/凑一百/凑一千', () {
    final j = jsonDecode(
      File('$_dir/data/math-g3-unit02-sum-pick-items.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final ids = (j['items'] as List).map((e) => e['id'] as String).toList();
    expect(ids.length, 5);
    for (var n = 1; n <= 5; n++) {
      expect(ids, isNot(contains('math.g3.v1.u02.sp00$n')));
    }
  });

  test('R5 近重复题已换情境：u01.a034、u02.a055', () {
    final a34 = _item('math-g3-unit01-apply-items.json', 'a034');
    expect(a34['stem']['text'], isNot(contains('面全是正方形')));
    final a55 = _item('math-g3-unit02-apply-items.json', 'a055');
    expect(a55['stem']['text'], isNot(contains('24 ÷ 4 + 2')));
  });
}
