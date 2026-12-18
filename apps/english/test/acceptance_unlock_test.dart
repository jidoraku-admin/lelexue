import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

void main() {
  final source = File('assets/data/pep/unit1.json').readAsStringSync();
  final unit = const UnitLoader().parse(source);

  test('验收通过标记默认未通过，旧存档缺字段时视为未通过', () {
    expect(Progress().acceptancePassed, isFalse);
    expect(Progress.fromJson({'stars': {}}).acceptancePassed, isFalse);
  });

  test('验收通过标记写入存档并可读回', () {
    final progress = Progress()..markAcceptancePassed();
    final restored = Progress.fromJson(progress.toJson());
    expect(restored.acceptancePassed, isTrue);
  });

  test('验收通过不改变本单元星级解锁规则', () {
    final path = Progress().path(unit);
    final progress = Progress()..markAcceptancePassed();
    // 第一关之后的关卡仍需前一关有星。
    expect(progress.isUnlocked(path, 1), isFalse);
    expect(progress.isUnlocked(path, 0), isTrue);
  });

  test('未通过验收的存档保持 acceptancePassed 为 false', () {
    final progress = Progress(acceptanceRemediation: const ['q-1']);
    final restored = Progress.fromJson(progress.toJson());
    expect(restored.acceptancePassed, isFalse);
    expect(restored.remediationPending, isTrue);
  });
}
