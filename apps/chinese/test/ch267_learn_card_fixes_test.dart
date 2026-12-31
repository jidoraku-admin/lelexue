// CH-267：学页字卡「讲错了」那批：读音、释义、提示语、结构、笔画数要互相对得上。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

Map<String, dynamic> _lesson(int u, int lesson) {
  final d = jsonDecode(
    File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return (d['lessons'] as List).cast<Map<String, dynamic>>().firstWhere(
    (l) => l['lesson'] == lesson,
  );
}

Map<String, dynamic> _card(int u, int lesson, String c) =>
    (_lesson(u, lesson)['charCards'] as Map)[c] as Map<String, dynamic>;

String _hints(int u, int lesson) => [
  for (final s in (_lesson(u, lesson)['screens'] as List))
    (s as Map)['hint'] ?? '',
].join('|');

void main() {
  test('假：提示语用「放假」（jià），不再用「假装」（jiǎ）', () {
    expect(_card(1, 2, '假')['pinyin'], 'jià');
    expect(_hints(1, 2), contains('放假'));
    expect(_hints(1, 2), isNot(contains('假装')));
  });

  test('吗：má 的释义讲「干吗」，疑问轻声 ma 单独说明', () {
    final c = _card(3, 10, '吗');
    expect(c['pinyin'], 'má');
    expect(c['meaning'], contains('干什么'));
    expect(c['meaning'], contains('轻声 ma'));
  });

  test('骨：本课读 gū（骨碌），提示语不再说成身体部位', () {
    expect(_card(4, 12, '骨')['pinyin'], 'gū');
    expect(_card(4, 12, '骨')['meaning'], contains('骨碌'));
    expect(_hints(4, 12), isNot(contains('胃、骨')));
  });

  test('嚼：笔画数与笔顺一致（20 画）', () {
    final c = _card(4, 12, '嚼');
    expect(c['strokeCount'], 20);
    expect((c['strokes'] as List).length, 20);
  });

  test('搭：课题「搭船」，释义和词语以乘坐为先', () {
    final c = _card(5, 14, '搭');
    expect(c['meaning'], startsWith('乘坐'));
    expect(c['words'], ['搭船']);
    expect(_hints(5, 14), contains('搭船'));
  });

  test('枚：量词不限于圆的东西，例子含邮票', () {
    expect(_card(2, 6, '枚')['meaning'], contains('邮票'));
    expect(_card(2, 6, '枚')['meaning'], isNot(contains('小而圆')));
  });

  test('崖、岸：结构是上下', () {
    expect(_card(6, 16, '崖')['structure'], '上下');
    expect(_card(7, 20, '岸')['structure'], '上下');
  });

  test('兴：xīng，提示语用「兴奋」，不用读 xìng 的「兴趣」', () {
    expect(_card(6, 18, '兴')['pinyin'], 'xīng');
    // 释义里「高兴」读 xìng，只能作为「本课不学」的对照出现，不能当作 xīng 的义项。
    expect(_card(6, 18, '兴')['meaning'], isNot(startsWith('高兴')));
    expect(_card(6, 18, '兴')['meaning'], contains('xìng，本课不学'));
    expect(_hints(6, 18), contains('兴奋'));
    expect(_hints(6, 18), isNot(contains('兴趣')));
  });

  test('楚：讲成古国名（楚江），不只是「清楚」', () {
    expect(_card(7, 20, '楚')['meaning'], contains('古国名'));
  });

  test('陆：释义含「陆续」', () {
    expect(_card(8, 25, '陆')['meaning'], contains('陆续'));
  });

  test('庭、挑：释义补上本课古诗里的用法（洞庭是湖名；挑促织是拨动）', () {
    expect(_card(2, 4, '庭')['meaning'], contains('洞庭'));
    expect(_card(2, 4, '挑')['meaning'], contains('拨动'));
  });
}
