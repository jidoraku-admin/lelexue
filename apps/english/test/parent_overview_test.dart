import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/parent_overview.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

void main() {
  final Unit unit = const UnitLoader().parse(
    File('assets/data/pep/unit1.json').readAsStringSync(),
  );

  test('新单元：未验收，无补救，已掌握为 0', () {
    final o = ParentOverview.of(unit, Progress());
    expect(o.acceptance, AcceptanceStatus.notAttempted);
    expect(o.acceptanceLabel, '尚未验收');
    expect(o.knowledgeMastered, 0);
    expect(o.knowledgeTotal, unit.knowledgePoints.length);
    expect(o.weakPoints, isEmpty);
    expect(o.starsTotal, unit.levels.length * 3);
  });

  test('验收未通过：进入补救，列出失分知识点名称', () {
    final kp = unit.knowledgePoints.first;
    final p = Progress()
      ..recordAcceptance(DateTime(2026, 12, 5))
      ..acceptanceRemediation.add(kp.id);
    final o = ParentOverview.of(unit, p);
    expect(o.acceptance, AcceptanceStatus.remediation);
    expect(o.acceptanceAttempts, 1);
    expect(o.weakPoints, [kp.name]);
  });

  test('验收通过：状态为通过', () {
    final p = Progress()
      ..recordAcceptance(DateTime(2026, 12, 5))
      ..markAcceptancePassed();
    expect(ParentOverview.of(unit, p).acceptance, AcceptanceStatus.passed);
  });

  test('星星如实累计', () {
    final level = unit.levels.first;
    final p = Progress()..record(level.id, 2);
    expect(ParentOverview.of(unit, p).starsEarned, 2);
  });
}
