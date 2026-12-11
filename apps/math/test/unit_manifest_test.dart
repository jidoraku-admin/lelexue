// MA-30：单元清单、按单元号加载、可选题干图片。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:material_ui/material_ui.dart';

String _one(Map<String, dynamic> stem, {String type = 'math.observe_choice'}) =>
    jsonEncode({
      'items': [
        {
          'itemType': type,
          'knowledgePoints': ['math.g3.v1.u02.k001'],
          'stem': stem,
          'options': [
            {'text': 'A'},
            {'text': 'B'},
          ],
          'answer': {'kind': 'choice', 'index': 0},
        },
      ],
    });

void main() {
  test('清单：单元号唯一，第 1 单元有数据，岛屿表与解锁表由清单生成', () {
    final nos = mathUnitManifest.map((u) => u.unitNo).toList();
    expect(nos.toSet().length, nos.length);
    expect(unitSpecFor(1)!.hasData, isTrue);
    expect(unitSpecFor(2)!.hasData, isFalse);
    expect(unitSpecFor(9), isNull);
    expect(mathIslands.map((i) => i.name), ['观察物体', '混合运算']);
    expect(const IslandUnlockTable().levelFor(2), 2);
  });

  test('允许题型按单元清单校验', () {
    final src = _one({'text': '题'}, type: 'math.match_viewpoint');
    expect(
      () => parseUnit01Items(src, allowedGames: {'observe_choice'}),
      throwsFormatException,
    );
    expect(
      parseUnit01Items(src, allowedGames: {'match_viewpoint'}),
      hasLength(1),
    );
  });

  test('题干图片可选：有则解析，无则为空', () {
    expect(parseUnit01Items(_one({'text': '题'})).single.imageAsset, isNull);
    expect(
      parseUnit01Items(
        _one({'text': '题', 'image': 'assets/images/a.png'}),
      ).single.imageAsset,
      'assets/images/a.png',
    );
  });

  testWidgets('未入库数据的单元显示读取失败而非崩溃', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Unit01Loader(unitNo: 2))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('题目数据读取失败'), findsOneWidget);
  });
}
