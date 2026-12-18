import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';

// PH-111-c：第一章观测关预测数据（决定 0024：题目走数据文件）。
void main() {
  final source = File('assets/pep/g8a/data/ch01_observation.json').readAsStringSync();

  test('数据文件可解析：3 个观测场景，id 唯一', () {
    final list = parseObservationScenarios(source);
    expect(list.length, 3);
    expect(list.map((s) => s.id).toSet().length, 3);
  });

  test('正确答案由数据推出：坡度更陡变大、更粗糙变小、路程更长不变', () {
    final byId = {for (final s in parseObservationScenarios(source)) s.id: s};
    expect(byId['ch01-obs-slope']!.correctTrend, SpeedTrend.faster);
    expect(byId['ch01-obs-rough']!.correctTrend, SpeedTrend.slower);
    expect(byId['ch01-obs-uniform']!.correctTrend, SpeedTrend.same);
  });

  test('三种预测恰有一种被判对', () {
    final ui = parseObservationUi(source);
    for (final s in parseObservationScenarios(source)) {
      final ok = SpeedTrend.values.where(s.isPredictionCorrect).toList();
      expect(ok.length, 1, reason: s.id);
      expect(s.conclusion(ok.single, ui), startsWith('预测正确'), reason: s.id);
    }
  });

  test('数据文件不含 correct/answer 字段，避免答案与数据不一致', () {
    expect(source.contains('"answer"'), isFalse);
    expect(source.contains('"correct'), isFalse);
  });

  test('非法数据被拒绝', () {
    expect(
      () => parseObservationScenarios('{"scenarios":[]}'),
      throwsA(isA<ObservationFormatException>()),
    );
    expect(
      () => parseObservationScenarios('[]'),
      throwsA(isA<ObservationFormatException>()),
    );
  });
}
