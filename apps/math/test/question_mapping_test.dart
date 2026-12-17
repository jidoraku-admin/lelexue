import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';

// 校验 docs/examples/unit01-k001-example.json 符合 S-13 契约 v1 的必填字段（draft），
// 且内容与现有 k001 数据一致（S-13-c 映射示例）。
void main() {
  final example = jsonDecode(
    File('docs/examples/unit01-k001-example.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('必填字段齐全（draft 可缺 explanation、review）', () {
    for (final key in [
      'id',
      'subject',
      'stage',
      'grade',
      'volume',
      'unit',
      'knowledgePoints',
      'itemType',
      'difficulty',
      'stem',
      'options',
      'answer',
      'source',
      'version',
      'status',
    ]) {
      expect(example.containsKey(key), isTrue, reason: '缺少 $key');
    }
  });

  test('取值符合契约', () {
    expect(example['subject'], 'math');
    expect(example['stage'], 'primary');
    expect(example['grade'], inInclusiveRange(1, 6));
    expect(example['volume'], 1);
    expect(example['difficulty'], inInclusiveRange(1, 5));
    expect(example['status'], 'draft');
    final kps = (example['knowledgePoints'] as List).cast<String>();
    expect(kps, isNotEmpty);
    for (final kp in kps) {
      expect(RegExp(r'^math\.g3\.v1\.u01\.k\d{3}$').hasMatch(kp), isTrue);
    }
    expect(
      RegExp(r'^math\.g3\.v1\.u01\.i\d{3}$').hasMatch(example['id'] as String),
      isTrue,
    );
    expect([
      'math.match_viewpoint',
      'math.observe_choice',
    ], contains(example['itemType']));
  });

  test('题干、选项、答案、hint 与现有 k001 一致', () {
    final source = File('assets/pep/g3a/data/math-g3-unit01-items.json')
        .readAsStringSync();
    final kp = (example['knowledgePoints'] as List).first as String;
    final k001 = parseUnit01Items(source).firstWhere((i) => i.id == kp);

    final options = (example['options'] as List)
        .map((o) => (o as Map)['text'] as String)
        .toList();
    expect(options.length, inInclusiveRange(2, 6));
    expect(options.toSet().length, options.length);
    final answer = example['answer'] as Map<String, dynamic>;
    expect(answer['kind'], 'choice');
    expect((example['stem'] as Map)['text'], k001.prompt);
    expect(options[answer['index'] as int], k001.answer);
    expect(options.toSet(), {k001.answer, ...k001.distractors});
    expect((example['params'] as Map)['hint'], k001.hint);
  });
}
