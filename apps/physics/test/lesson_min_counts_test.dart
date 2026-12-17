import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_sublimation_questions.dart';

// PH-IN-9：核对设计稿（physics-by-lesson-design.md 第 5 节）中「待核」课的最少题量。
// 观测关每课不少于 3 轮；概念关不少于 5 题。
List _list(String file, String key) =>
    (jsonDecode(File('assets/pep/g8a/data/$file').readAsStringSync())
        as Map<String, dynamic>)[key] as List;

void main() {
  test('三/2 熔化观测：曲线加选择题轮数不少于 3', () {
    expect(
        _list('ch03-melting-observation.json', 'curves').length +
            _list('ch03-melting-observation.json', 'questions').length,
        greaterThanOrEqualTo(3));
  });

  test('三/3 沸腾观测：题数不少于 3', () {
    expect(_list('ch03-boiling-observation.json', 'questions').length,
        greaterThanOrEqualTo(3));
  });

  test('三/4 升华凝华：排序题加选择题不少于 5', () {
    expect(ch03SublimationSortQuestions.length + 1, greaterThanOrEqualTo(5));
  });

  test('四/1-4 各观测关不少于 3 轮', () {
    expect(_list('ch04-straight-light-observation.json', 'scenarios').length,
        greaterThanOrEqualTo(3));
    expect(_list('ch04-observation-reflection.json', 'readings').length,
        greaterThanOrEqualTo(3));
    expect(_list('ch04-observation-mirror-image.json', 'readings').length,
        greaterThanOrEqualTo(3));
    expect(
        _list('ch04-observation-refraction.json', 'predictions').length +
            _list('ch04-observation-refraction.json', 'builds').length,
        greaterThanOrEqualTo(3));
  });

  test('五/3 凸透镜成像观测不少于 3 轮', () {
    expect(_list('ch05-observation-lens-image.json', 'stages').length,
        greaterThanOrEqualTo(3));
  });

  test('六/3 密度测量观测不少于 3 轮', () {
    expect(_list('ch06-observation-density.json', 'predictions').length,
        greaterThanOrEqualTo(3));
  });
}
