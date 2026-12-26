// S-56-b（决定 0094）：化学式下标、上标用共通字体子集渲染的 golden 与组件断言。
// 更新基准：flutter test --update-goldens test/widgets/lx_subscript_golden_test.dart
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _lines = [
  'H₂O  CO₂  SO₄²⁻  NH₄⁺',
  'Fe₂O₃  Fe³⁺  Ca(OH)₂',
  '₀₁₂₃₄₅₆₇₈₉  ⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻',
];

void main() {
  testWidgets('golden 下标上标字形（Regular 与 Bold）', (tester) async {
    for (final w in ['Regular', 'Bold']) {
      final bytes =
          File('assets/fonts/NotoSansSC-$w-subset.ttf').readAsBytesSync();
      final loader = FontLoader('LxSubTest$w')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
    await tester.binding.setSurfaceSize(const Size(390, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in _lines)
                Text(l,
                    key: ValueKey(l),
                    style: const TextStyle(
                        fontFamily: 'LxSubTestRegular',
                        fontSize: 24,
                        color: Colors.black)),
              for (final l in _lines)
                Text(l,
                    style: const TextStyle(
                        fontFamily: 'LxSubTestBold',
                        fontSize: 24,
                        color: Colors.black)),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    for (final l in _lines) {
      expect(tester.getSize(find.byKey(ValueKey(l))).width, greaterThan(40));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/subscripts_390.png'));
  });
}
