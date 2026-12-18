import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/acceptance_gate.dart';

import 'support/unit_files.dart';

void main() {
  final points = loadUnitFile('pep/unit1.json').knowledgePoints;

  test('单元内所有知识点都达到 2★ 才解锁', () {
    final all = {for (final p in points) '${p.id}#2'};
    expect(acceptanceUnlocked(unitPoints: points, mastered: all), isTrue);

    final missingOne = {...all}..remove('${points.last.id}#2');
    expect(
      acceptanceUnlocked(unitPoints: points, mastered: missingOne),
      isFalse,
    );
  });

  test('只有 1★ 或进行中不算 2★（只认 #2 标记）', () {
    final oneStar = {for (final p in points) p.id};
    expect(acceptanceUnlocked(unitPoints: points, mastered: oneStar), isFalse);
  });

  test('空单元不解锁', () {
    expect(
      acceptanceUnlocked(unitPoints: const [], mastered: const {}),
      isFalse,
    );
  });

  test('pointsBelowTwoStars 按单元顺序列出未到 2★ 的知识点', () {
    final mastered = {'${points[0].id}#2', '${points[2].id}#2'};
    final below = pointsBelowTwoStars(unitPoints: points, mastered: mastered);
    expect(below.map((p) => p.id).toList(), [
      points[1].id,
      for (var i = 3; i < points.length; i++) points[i].id,
    ]);
    expect(
      pointsBelowTwoStars(
        unitPoints: points,
        mastered: {for (final p in points) '${p.id}#2'},
      ),
      isEmpty,
    );
  });
}
