import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/ui/story_film_page.dart';
import 'package:lelexue_english/ui/story_intro_page.dart';
import 'package:lelexue_english/ui/unit_map_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/story_film/story_film_all.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-298：单元页「看故事」入口。
Map<String, dynamic> _unitJson() =>
    jsonDecode(File('assets/data/pep/unit1.json').readAsStringSync())
        as Map<String, dynamic>;

const _filmJson = {
  'id': 'en-g3a-u1',
  'title': '小狮子的新朋友',
  'url': 'english/en-g3a-u1.mp4',
  'durationSec': 90,
  'subtitles': [
    {'startMs': 0, 'endMs': 2000, 'text': 'Hello!'},
  ],
};

void main() {
  test('单元数据没有 storyFilm 时为 null（不显示卡片）', () {
    final u = const UnitLoader().parse(jsonEncode(_unitJson()));
    expect(u.storyFilm, isNull);
  });

  test('单元数据带 storyFilm 时读出片子；格式不对时不抛错', () {
    final j = _unitJson()..['storyFilm'] = _filmJson;
    final u = const UnitLoader().parse(jsonEncode(j));
    expect(u.storyFilm?.id, 'en-g3a-u1');
    expect(u.storyFilm?.cues.single.text, 'Hello!');

    final bad = _unitJson()..['storyFilm'] = {'id': 'x'};
    expect(const UnitLoader().parse(jsonEncode(bad)).storyFilm, isNull);
  });

  testWidgets('单元页没有片子时不出现「看故事」卡片，界面不变', (tester) async {
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(
        home: UnitMapPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(StoryFilmCard), findsNothing);
    expect(find.text('动画开场'), findsOneWidget);
  });

  testWidgets('片子打不开时退回原开场故事', (tester) async {
    StoryFilmConfig.baseUrl = ''; // 相对地址无法解析 → 加载失败
    SpeechPlayer.enabled = false;
    final film = StoryFilm.tryFromJson(_filmJson)!;
    await tester.pumpWidget(
      MaterialApp(
        home: StoryFilmPage(
          film: film,
          unitAssetPath: 'assets/data/pep/unit1.json',
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(StoryIntroPage), findsOneWidget);
  });
}
