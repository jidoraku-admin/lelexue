import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_explain.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-89：成片清单（docs/data/physics-film-manifest.json）数据测试与待片兜底组件测试。
const _raw = '''
{"source":"测试","authored_by":"human","lessons":[
{"lessonId":"a","screens":[{"type":"phenomenon","text":"现象一"}]}]}
''';

Map<String, dynamic> _manifest() => jsonDecode(
  File('../../docs/data/physics-film-manifest.json').readAsStringSync(),
);

void main() {
  final m = _manifest();
  final lessons = (m['lessons'] as List).cast<Map<String, dynamic>>();
  final units = (m['units'] as List).cast<Map<String, dynamic>>();
  final scripts = parseExplainScripts(
    File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync(),
  );

  void checkEntry(String where, Map<String, dynamic> e) {
    final status = e['status'];
    expect(['已定稿', '待片'], contains(status), reason: where);
    if (status == '已定稿') {
      final v = e['version'];
      expect(v, isA<int>(), reason: '$where 版本号');
      expect(e['workId'], isA<String>(), reason: '$where 作品号');
      final file = e['file'] as String? ?? '';
      expect(file.contains('_v$v') || RegExp(r'[0-9a-f]{8,}').hasMatch(file),
          isTrue,
          reason: '$where 文件名须带版本或哈希');
      expect((e['subtitleFile'] as String? ?? '').isNotEmpty, isTrue,
          reason: '$where 字幕');
    } else {
      for (final k in ['workId', 'version', 'file', 'subtitleFile']) {
        expect(e[k], isNull, reason: '$where 待片不得填 $k');
      }
    }
  }

  test('清单逐课覆盖 22 课与 6 个单元，课键与讲解稿一致', () {
    expect(lessons.map((e) => e['lessonId']).toSet(), scripts.keys.toSet());
    expect(lessons.length, 22);
    expect(units.map((e) => e['unit']).toList(), [1, 2, 3, 4, 5, 6]);
  });

  test('每条清单项合规；输出已接入/待片课次', () {
    final done = <String>[];
    final pending = <String>[];
    for (final l in lessons) {
      final e = l['explain'] as Map<String, dynamic>;
      checkEntry('${l['lessonId']} 讲解片', e);
      (e['status'] == '已定稿' ? done : pending).add(l['lessonId'] as String);
    }
    for (final u in units) {
      checkEntry('第 ${u['unit']} 单元故事片', u['storyFilm'] as Map<String, dynamic>);
    }
    // ignore: avoid_print
    print('已接入 ${done.length} 课：$done；待片 ${pending.length} 课：$pending');
    expect(done.length + pending.length, 22);
  });

  test('app 内清单副本与 docs 清单一致', () {
    final app = jsonDecode(
      File('assets/pep/g8a/explain/film_manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    Map<String, Object?> pick(Map l) => {'id': l['lessonId'], 'e': l['explain']};
    expect([for (final l in app['lessons'] as List) pick(l)],
        [for (final l in lessons) pick(l)]);
    expect(app['units'], m['units']);
    expect(app['updated'], m['updated']);
  });

  test('applyFilmManifest：已定稿课得到成片路径，待片课保持无片', () {
    const mf = '''
{"updated":"2026-12-25","lessons":[
{"lessonId":"ch01-l1","explain":{"status":"已定稿","workId":"w","version":2,"file":"x_v2.mp4","subtitleFile":"x_v2.vtt"}},
{"lessonId":"ch01-l2","explain":{"status":"待片"}}]}''';
    final r = applyFilmManifest(scripts, mf);
    expect(r['ch01-l1']!.clips.single.videoPath, 'x_v2.mp4');
    expect(r['ch01-l1']!.clips.single.isPlayable, isTrue);
    expect(r['ch01-l2']!.clips.where((c) => c.isPlayable), isEmpty);
    expect(applyFilmManifest(scripts, 'bad'), same(scripts));
  });

  // 待片课：学页第一屏出文字讲解兜底，不出播放入口。
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  for (final key in ['ch01-l2', 'ch03-l3', 'ch06-l2']) {
    testWidgets('$key 待片显示文字兜底', (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final entry = lessons.firstWhere((e) => e['lessonId'] == key);
      expect((entry['explain'] as Map)['status'], '待片');
      await t.pumpWidget(
        MaterialApp(
          home: LearnLessonPage(
            title: 't',
            lesson: parseLearnChapter(_raw).first,
            texts: texts,
            explain: scripts[key],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });
  }
}
