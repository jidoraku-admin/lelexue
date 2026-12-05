import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/readings.dart';
import 'package:lelexue_physics/first_slice_questions.dart';

// PH-110-b：P1 题目数据文件与现有 Dart 常量逐题一致（常量在 PH-110-e 删除）。
void main() {
  final bank = jsonDecode(File('assets/data/ch01-p1-ruler.json').readAsStringSync())
      as Map<String, dynamic>;
  final items = (bank['items'] as List).cast<Map<String, dynamic>>();

  test('题数、id、知识点、状态符合映射表', () {
    expect(items.length, firstSliceQuestions.length);
    for (var i = 0; i < items.length; i++) {
      expect(items[i]['id'], 'physics.g8.v1.u01.i${101 + i}');
      expect(items[i]['knowledgePoints'], ['physics.g8.v1.u01.k001']);
      expect(items[i]['itemType'], 'physics.ruler_read');
      expect(items[i]['status'], 'draft');
      expect((items[i]['explanation'] as Map)['text'], isNotEmpty);
    }
  });

  test('题干、刻度、答案与 Dart 常量一致', () {
    for (var i = 0; i < items.length; i++) {
      final q = firstSliceQuestions[i] as RulerQuestion;
      final p = items[i]['params'] as Map<String, dynamic>;
      expect((items[i]['stem'] as Map)['text'], q.prompt);
      expect((p['startCm'] as num).toDouble(), q.startCm);
      expect((p['endCm'] as num).toDouble(), q.endCm);
      expect((p['toleranceCm'] as num).toDouble(), rulerToleranceCm);
      final accepted =
          ((items[i]['answer'] as Map)['accepted'] as List).single as String;
      expect(accepted, '${q.trueLengthCm.toStringAsFixed(2)} cm');
    }
  });
}
