import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';

// 测试直接读取仓库中的真实数据文件（测试运行目录为 apps/math）。
const _dataPath = '../../docs/data/math-g3-unit01-items.json';

void main() {
  test('读取仓库中的第 1 单元数据文件（题目契约结构）', () {
    final items = parseUnit01Items(File(_dataPath).readAsStringSync());
    // MA-07-e：每个知识点 5 题，按知识点连续排列。
    expect(items.length, 30);
    expect(items.map((i) => i.id).toSet(), {
      'math.g3.v1.u01.k001',
      'math.g3.v1.u01.k002',
      'math.g3.v1.u01.k003',
      'math.g3.v1.u01.k004',
      'math.g3.v1.u01.k005',
      'math.g3.v1.u01.k006',
    });
    expect(items[5].options, ['3', '1', '2']);
    expect(items[5].game, 'observe_choice');
    expect(items[0].game, 'match_viewpoint');
    expect(
      items.every((i) => i.hint != null && i.hint!.startsWith('视视：')),
      isTrue,
    );
  });

  test('answer.index 不在第 0 位时，答案取对应选项，其余为干扰项', () {
    final item = parseUnit01Items(
      _one({
        'answer': {'kind': 'choice', 'index': 2},
      }),
    ).single;
    expect(item.answer, '3');
    expect(item.distractors, ['2', '1']);
  });

  test('没有 params.hint 时 hint 为空', () {
    final item = parseUnit01Items(_one({'params': <String, dynamic>{}})).single;
    expect(item.hint, isNull);
  });

  test('hint 为空字符串时报错', () {
    expect(
      () => parseUnit01Items(
        _one({
          'params': {'hint': ''},
        }),
      ),
      throwsFormatException,
    );
  });

  test('缺少 items 或为空时报错', () {
    expect(() => parseUnit01Items('{}'), throwsFormatException);
    expect(() => parseUnit01Items('{"items": []}'), throwsFormatException);
  });

  test('knowledgePoints 为空或编码不合法时报错', () {
    expect(
      () => parseUnit01Items(_one({'knowledgePoints': <String>[]})),
      throwsFormatException,
    );
    expect(
      () => parseUnit01Items(
        _one({
          'knowledgePoints': ['math.g3.v1.u1.k1'],
        }),
      ),
      throwsFormatException,
    );
  });

  test('重复知识点时报错', () {
    final source = jsonEncode({
      'items': [_item(), _item()],
    });
    expect(() => parseUnit01Items(source), throwsFormatException);
  });

  test('未知题型时报错', () {
    expect(
      () => parseUnit01Items(_one({'itemType': 'math.unknown'})),
      throwsFormatException,
    );
    expect(
      () => parseUnit01Items(_one({'itemType': 'observe_choice'})),
      throwsFormatException,
    );
  });

  test('选项重复或少于两项时报错', () {
    expect(
      () => parseUnit01Items(
        _one({
          'options': [
            {'text': '1'},
            {'text': '1'},
          ],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseUnit01Items(
        _one({
          'options': [
            {'text': '1'},
          ],
        }),
      ),
      throwsFormatException,
    );
  });

  test('answer.kind 不是 choice 或 index 越界时报错', () {
    expect(
      () => parseUnit01Items(
        _one({
          'answer': {'kind': 'text', 'index': 0},
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseUnit01Items(
        _one({
          'answer': {'kind': 'choice', 'index': 3},
        }),
      ),
      throwsFormatException,
    );
  });
}

Map<String, dynamic> _item([Map<String, dynamic> overrides = const {}]) => {
  'knowledgePoints': ['math.g3.v1.u01.k001'],
  'itemType': 'math.observe_choice',
  'stem': {'text': '从左边看，看到几个方块？'},
  'options': [
    {'text': '2'},
    {'text': '1'},
    {'text': '3'},
  ],
  'answer': {'kind': 'choice', 'index': 0},
  'params': {'hint': '视视：数一数。'},
  ...overrides,
};

String _one(Map<String, dynamic> overrides) => jsonEncode({
  'items': [_item(overrides)],
});
