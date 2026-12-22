import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';

// MA-04-d：k001–k006 经 items_loader 与 judge 的接入校验（#3）。
// 直接读取应用实际打包的资源文件（测试运行目录为 apps/math），
// 并确认它与 docs/data 中的源数据一致，防止两份数据漂移。
const _assetPath = 'assets/pep/g3a/data/math-g3-unit01-items.json';
const _sourcePath = '../../docs/data/math-g3-unit01-items.json';

void main() {
  final source = File(_assetPath).readAsStringSync();
  final items = parseUnit01Items(source);

  test('打包资源与 docs/data 源数据内容一致', () {
    expect(File(_sourcePath).readAsStringSync(), source);
  });

  test('20 道题全部可解析，每个知识点不少于 5 题，玩法均在本单元允许范围内', () {
    expect(items.length, 20);
    final perKp = <String, int>{};
    for (final item in items) {
      perKp[item.id] = (perKp[item.id] ?? 0) + 1;
    }
    expect(perKp.length, 4);
    expect(perKp.values.every((n) => n >= 5), isTrue);
    for (final item in items) {
      expect(unit01Games, contains(item.game), reason: item.id);
    }
  });

  test('每道题的选项为 答案 + 干扰项，三项互不重复', () {
    for (final item in items) {
      expect(item.options.length, 3, reason: item.id);
      expect(item.options.toSet().length, item.options.length, reason: item.id);
      expect(item.options.first, item.answer, reason: item.id);
    }
  });

  test('选中答案判为正确', () {
    for (final item in items) {
      expect(judgeChoice(item, item.answer), isTrue, reason: item.id);
    }
  });

  test('选中任一干扰项判为错误', () {
    for (final item in items) {
      for (final distractor in item.distractors) {
        expect(
          judgeChoice(item, distractor),
          isFalse,
          reason: '${item.id} 干扰项 $distractor',
        );
      }
    }
  });

  test('选项之外的作答一律判为错误', () {
    for (final item in items) {
      expect(judgeChoice(item, ''), isFalse, reason: item.id);
      expect(
        judgeChoice(item, '${item.answer}（非选项）'),
        isFalse,
        reason: item.id,
      );
    }
  });

  test('知识点编码符合 math.gN.vV.uUU.kSSS 格式', () {
    for (final item in items) {
      expect(isValidKnowledgePointId(item.id), isTrue, reason: item.id);
    }
  });
}
