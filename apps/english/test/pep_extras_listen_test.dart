import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/pep_extras_page.dart';
import 'package:material_ui/material_ui.dart';

/// 「听一听，xx 以哪个字母开头」：有「听单词」按钮可反复听；选项占满宽；答对后选项有标记。
void main() {
  setUp(() {
    (rootBundle as CachingAssetBundle).clear();
    SpeechPlayer.enabled = false;
  });

  testWidgets('字母听音题有听单词按钮，选项占满宽', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PepExtrasPage(unitCode: 'Unit 1')),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const Key('letter-q0-listen')).evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.byKey(const Key('letter-q0-listen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('letter-q0-listen')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final w = tester.getSize(find.byKey(const Key('letter-q0-option-0'))).width;
    expect(w, greaterThan(250));
  });
}
