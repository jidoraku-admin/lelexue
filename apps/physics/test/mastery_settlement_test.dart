import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/hub_texts.dart';
import 'package:lelexue_physics/mastery/mastery_settlement.dart';

void main() {
  group('识别类（1★）', () {
    test('不足 5 题不计 1★', () {
      expect(
        starsEarned(
          kind: MasteryKind.recognition,
          results: [true, true, true, true],
        ),
        0,
      );
    });
    test('5 题 4 对（80%）达到 1★', () {
      expect(
        starsEarned(
          kind: MasteryKind.recognition,
          results: [true, true, true, true, false],
        ),
        1,
      );
    });
    test('5 题 3 对（60%）未达到 1★', () {
      expect(
        starsEarned(
          kind: MasteryKind.recognition,
          results: [true, true, true, false, false],
        ),
        0,
      );
    });
  });

  group('应用类（2★）', () {
    test('全对且不少于 5 题达到 2★', () {
      expect(
        starsEarned(
          kind: MasteryKind.application,
          results: List.filled(5, true),
        ),
        2,
      );
    });
    test('正确率不足 80% 时为 0★，不因识别达标而给 1★', () {
      expect(
        starsEarned(
          kind: MasteryKind.application,
          results: [true, true, false, false, false],
        ),
        0,
      );
    });
  });

  group('结算文字', () {
    test('应用类达到 2★ 时提示经验与首次发放', () {
      final text = settlementText(
        kind: MasteryKind.application,
        results: List.filled(5, true),
      );
      expect(text, contains('应用关已通过'));
      expect(text, contains('获得经验 $physicsLevel2Experience'));
      expect(text, contains('仅首次发放'));
    });
    test('识别类未达标时说明门槛', () {
      final text = settlementText(
        kind: MasteryKind.recognition,
        results: [true, false],
      );
      expect(text, contains('识别关还没通过'));
    });
    test('识别类达标与应用类未达标文案读自数据', () {
      expect(
        settlementText(
          kind: MasteryKind.recognition,
          results: List.filled(5, true),
        ),
        HubTexts.cached!['settleRecogPass'],
      );
      expect(
        settlementText(kind: MasteryKind.application, results: [true, false]),
        HubTexts.cached!['settleAppFail'],
      );
    });
  });
}
