import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/concept_list_page.dart';
import 'package:lelexue_english/ui/unit_map_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('新学讲解列表：5 个入口（002 告别已摘除），点开可进入对应动画页', (tester) async {
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(const MaterialApp(home: ConceptListPage()));
    for (final id in ['001', '003', '004', '005', '006']) {
      expect(find.byKey(ValueKey<String>('concept-$id')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey<String>('concept-001')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ConceptListPage), findsNothing);
  });

  testWidgets('单元地图（Unit 1）有「新学讲解」入口并可打开列表', (tester) async {
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(
        home: UnitMapPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const ValueKey<String>('concept-entry'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(ConceptListPage), findsOneWidget);
  });
}
