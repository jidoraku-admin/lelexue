// EN-T-760：单元页的「单元测试」入口——能看到、没学完也能点进入口页（先试试）。
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('第 1 单元页有单元测试入口，没学完提示还差几课，点进入口页', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await t.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await t.pumpAndSettle();
    final open = find.byKey(
      const ValueKey<String>('english-unit-exam-open-u01'),
    );
    await t.scrollUntilVisible(
      open,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(open);
    await t.pumpAndSettle();
    expect(find.textContaining('没到 2★'), findsOneWidget);
    await t.tap(open);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
