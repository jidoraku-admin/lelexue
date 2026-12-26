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

  testWidgets('arm、help、can 有对应图标，不是首字圆标（EN-T-410）', (t) async {
    for (final w in ['arm', 'help', 'can']) {
      expect(hasDedicatedIcon(w), isTrue, reason: w);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: wordPicture(w, size: 64))),
      );
      expect(find.byType(Icon), findsOneWidget, reason: w);
    }
  });

  testWidgets('brown、seven 没有专门图标但有自制插画：用插画，不用字母圆标（EN-T-503）', (t) async {
    for (final w in ['brown', 'seven', 'nine']) {
      expect(hasDedicatedIcon(w), isFalse, reason: w);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: wordPicture(w, size: 64))),
      );
      expect(find.text(w.substring(0, 1).toUpperCase()), findsNothing, reason: w);
    }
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
