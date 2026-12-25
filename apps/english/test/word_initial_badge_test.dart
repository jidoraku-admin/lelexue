import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/word_icon.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('没有合适图的词用首字圆标，不用通用图标（EN-T-408）', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: wordPicture('zebra-unknown', size: 40))),
    );
    expect(find.text('Z'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('arm 经 wordPicture（找拼写错、考场切磋共用）显示首字圆标 A，无图标（EN-T-392）', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: wordPicture('arm', size: 64))),
    );
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  test('扫描：所有词卡 en 的配图字段不取通用图标（EN-T-408）', () {
    final generic = {Icons.star, Icons.star_border, Icons.auto_awesome};
    final dir = Directory('assets/data/pep/cards');
    for (final f in dir.listSync().whereType<File>()) {
      final text = f.readAsStringSync();
      for (final m in RegExp(r'"en":\s*"([^"]+)"').allMatches(text)) {
        expect(generic.contains(wordIcon(m.group(1)!)), isFalse,
            reason: m.group(1));
      }
    }
  });
}
