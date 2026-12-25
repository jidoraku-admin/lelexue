import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/fragment_word_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('碎片拼词页音效实测：点对出一声轻响，点错不出声', (tester) async {
    final sounds = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') sounds.add('${call.arguments}');
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(
      const MaterialApp(
        home: FragmentWordPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    // 逐片试点：点对的出声，点错的不出声；每个碎片只点一次。
    var tapped = 0;
    for (var i = 0; i < 12; i++) {
      final f = find.byKey(ValueKey('fragment-chip-$i'));
      if (f.evaluate().isEmpty) break;
      final before = sounds.length;
      await tester.tap(f, warnIfMissed: false);
      await tester.pump();
      tapped++;
      expect(sounds.length - before <= 1, isTrue);
    }
    expect(tapped > 0, isTrue);
    expect(sounds.isNotEmpty, isTrue, reason: '至少点对过一片，应出声');
    expect(sounds.every((a) => a.contains('click')), isTrue);
    expect(sounds.length < tapped, isTrue, reason: '点错的碎片不应出声');
  });
}
