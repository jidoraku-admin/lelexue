import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/ch01_fixture.dart';

// 校验 docs/examples/ch01-p4-example.json 符合 S-13 契约 v1 的必填字段，
// 且内容与现有 P4 第 1 题一致（PH-110-a 映射示例）。
void main() {
  final example = jsonDecode(
    File('docs/examples/ch01-p4-example.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('必填字段齐全', () {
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
      'explanation',
      'source',
      'version',
      'status',
    ]) {
      expect(example.containsKey(key), isTrue, reason: '缺少 $key');
    }
  });

  test('取值符合契约', () {
    expect(example['subject'], 'physics');
    expect(example['stage'], 'junior');
    expect(example['grade'], inInclusiveRange(7, 9));
    expect(example['volume'], 1);
    expect(example['difficulty'], inInclusiveRange(1, 5));
    expect(example['status'], 'draft');
    final kps = (example['knowledgePoints'] as List).cast<String>();
    expect(kps, isNotEmpty);
    for (final kp in kps) {
      expect(RegExp(r'^physics\.g8\.v1\.u01\.k\d{3}$').hasMatch(kp), isTrue);
    }
    expect(
      RegExp(r'^physics\.g8\.v1\.u01\.i\d{3}$')
          .hasMatch(example['id'] as String),
      isTrue,
    );
  });

  test('选项与答案与现有 P4 第 1 题一致', () {
    final options = (example['options'] as List)
        .map((o) => (o as Map)['text'] as String)
        .toList();
    expect(options.length, inInclusiveRange(2, 6));
    expect(options.toSet().length, options.length);
    final answer = example['answer'] as Map<String, dynamic>;
    expect(answer['kind'], 'choice');
    final q = p4FrameQuestions.first;
    expect((example['stem'] as Map)['text'], q.prompt);
    // 题库解析按题 id 洗牌（PH-IN-62）：选项集合一致，正确选项文字一致。
    expect(options.toSet(), q.options.toSet());
    expect(options[answer['index'] as int], q.options[q.correctIndex]);
  });
}
