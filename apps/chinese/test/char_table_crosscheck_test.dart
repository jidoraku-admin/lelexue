import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

/// CH-93：单元生字数据（unit-chars）与教材识字表/写字表（char-lists）交叉核对。
/// 单元数据里的每个字都必须在教材字表里，防止再出现 解/呜/晴 之类错字。
void main() {
  const dir = '$testDocsDataDir/chinese-$defaultChineseVolume';
  final units = jsonDecode(
    File('$dir-unit-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lists = jsonDecode(
    File('$dir-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final shizi = (lists['shiziBiao_p109_p111'] as String).split('').toSet();
  final xiezi = (lists['xiezibiao_p112_p113'] as String).split('').toSet();
  final header = <String>{};
  final grid = <String>{};
  for (final u in units['units'] as List) {
    for (final l in (u as Map)['lessons'] as List) {
      header.addAll(((l as Map)['headerChars'] as List?)?.cast<String>() ?? []);
      grid.addAll((l['writeGrid'] as List?)?.cast<String>() ?? []);
    }
  }

  test('课文识字表字都在教材识字表内', () {
    expect(header.difference(shizi), isEmpty);
  });

  test('课文写字格字都在教材写字表内', () {
    expect(grid.difference(xiezi), isEmpty);
  });

  test('已更正的 11 个字在教材字表里', () {
    for (final good in '孵吗睛嚼舍贞笋侦毅睬威'.split('')) {
      expect(
        shizi.contains(good) || xiezi.contains(good),
        isTrue,
        reason: good,
      );
    }
  });
}
