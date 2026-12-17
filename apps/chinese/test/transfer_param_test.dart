// CH-08-b：举一反三变体题只来自传入的单元数据，不依赖第 1 单元具体内容，不依赖 AI 网关（0017、0025 第 2 条）。

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';

/// 假资源包：以第 1 单元文件为底，按 [mutate] 改写后作为任意单元返回。
class _Bundle extends CachingAssetBundle {
  _Bundle(this.mutate);
  final void Function(Map<String, dynamic>) mutate;

  @override
  Future<ByteData> load(String key) => throw UnimplementedError(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final json = jsonDecode(
      File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    mutate(json);
    return jsonEncode(json);
  }
}

void main() {
  test('变体题题目、选项与答案全部来自传入数据', () async {
    final data = await loadUnitData(
      2,
      _Bundle((j) {
        j['unit'] = 2;
        j['stepTransfer'] = {
          'questions': [
            {
              'id': 'u2-tr1',
              'sentence': '春天来了，花园里一片___。',
              'options': ['热闹', '糊涂'],
              'answerIndex': 0,
            },
          ],
        };
      }),
    );
    final cfg = buildTransferConfig(data, (_) {});
    expect(cfg.questions.length, 1);
    final q = cfg.questions.single;
    expect(q.id, 'u2-tr1');
    expect(q.answer.prompt, '热闹');
    expect(q.options.map((o) => o.id).toSet().length, q.options.length);
    expect(q.options, contains(q.answer));
  });

  test('单元数据没有变体题块时变体题为空，不回退第 1 单元', () async {
    final data = await loadUnitData(
      2,
      _Bundle((j) => j.remove('stepTransfer')),
    );
    expect(data.transferFills, isEmpty);
    expect(() => buildTransferConfig(data, (_) {}), throwsArgumentError);
  });

  test('变体题数量与数据一致，且每题答案在选项内', () async {
    final data = await loadUnitData(2, _Bundle((_) {}));
    final cfg = buildTransferConfig(data, (_) {});
    expect(cfg.questions.length, data.transferFills.length);
    expect(cfg.questions, isNotEmpty);
    for (final q in cfg.questions) {
      expect(q.options, contains(q.answer));
    }
  });
}
