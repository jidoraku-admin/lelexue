import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/explain_loader.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

/// CH-145：成片清单逐课核对（数据）＋学习页入口（组件）。
void main() {
  Map<String, dynamic> read(String p) =>
      jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
  final manifest = read('$testVolumeDir/chinese-film-manifest.json');
  final explainData = read('$testVolumeDir/chinese-explain-clips.json');
  final lessons = (manifest['lessons'] as List).cast<Map<String, dynamic>>();
  final units = (manifest['units'] as List).cast<Map<String, dynamic>>();
  final hash = RegExp(r'(v\d+|[0-9a-f]{8,})');

  void checkEntry(Map<String, dynamic> e, String who) {
    if (e['status'] == '已定稿') {
      expect(e['version'], isNotNull, reason: who);
      expect(e['file'], matches(hash), reason: '$who 文件名须带版本或哈希');
      expect((e['captions'] as String?) ?? '', isNotEmpty, reason: '$who 字幕');
      // 决定 0095 第 4 条：审核人一栏非空（自查定稿标记或真人签名），审核时间一栏非空；都不许留空。
      expect(e['reviewedBy'], isA<String>(), reason: '$who 审核人');
      expect(
        (e['reviewedBy'] as String).trim(),
        isNotEmpty,
        reason: '$who 审核人一栏非空（自查定稿标记或真人签名）',
      );
      expect(e['reviewedAt'], isA<String>(), reason: '$who 审核时间');
      expect(
        (e['reviewedAt'] as String).trim(),
        isNotEmpty,
        reason: '$who 审核时间一栏非空',
      );
      expect(
        DateTime.tryParse(e['reviewedAt'] as String),
        isNotNull,
        reason: '$who 审核时间须是日期',
      );
      // 是真人签名，或者正好等于固定标记；不许写成标记的变体（如带「自查」字样的别的写法）。
      final by = e['reviewedBy'] as String;
      expect(
        by == chineseSelfCheckMark || !by.contains('自查'),
        isTrue,
        reason: '$who 审核人须是真人签名或正好等于「$chineseSelfCheckMark」',
      );
      if (by == chineseSelfCheckMark) {
        expect(
          e['reviewedAt'],
          chineseSelfCheckAt,
          reason: '$who 自查定稿条目的审核时间是定稿日期占位，不是真人审核时间',
        );
      }
    } else {
      expect(e['status'], '待片', reason: who);
      expect(
        [
          e['version'],
          e['file'],
          e['captions'],
          e['reviewedBy'],
          e['reviewedAt'],
        ],
        everyElement(isNull),
        reason: '$who 待片不得写成已有',
      );
    }
  }

  test('26 课、8 单元逐条登记，课次与讲解数据一致，状态合法', () {
    expect(lessons.map((l) => l['lessonNo']), List.generate(26, (i) => i + 1));
    expect(units.map((u) => u['unit']), List.generate(8, (i) => i + 1));
    final ids = (explainData['lessons'] as List)
        .map((l) => (l as Map)['lessonId'])
        .toList();
    expect(lessons.map((l) => l['lessonId']).toList(), ids);
    final clipIds = (explainData['clips'] as List).map((c) => (c as Map)['id']);
    for (final l in lessons) {
      expect(clipIds, contains((l['explain'] as Map)['clipId']));
      checkEntry(l['explain'] as Map<String, dynamic>, '${l['lessonId']}');
    }
    for (final u in units) {
      checkEntry(u['storyFilm'] as Map<String, dynamic>, '单元${u['unit']}');
    }
  });

  test('故事片清单与单元目录 storyFilm 一致（目录没有片就必须待片）', () {
    final toc = read('$testVolumeDir/toc.json');
    for (final u in (toc['units'] as List).cast<Map<String, dynamic>>()) {
      final m = units.firstWhere((x) => x['unit'] == (u['unit'] ?? u['no']));
      final st = (m['storyFilm'] as Map)['status'];
      expect(u['storyFilm'] != null, st == '已定稿', reason: '单元${m['unit']}');
    }
  });

  test('输出已接入/待片课次清单', () {
    final ok = [
      for (final l in lessons)
        if ((l['explain'] as Map)['status'] == '已定稿') l['lessonNo'],
    ];
    final wait = [
      for (final l in lessons)
        if ((l['explain'] as Map)['status'] != '已定稿') l['lessonNo'],
    ];
    // ignore: avoid_print
    print('讲解片已接入课次：$ok；待片课次：$wait');
    expect(ok.length + wait.length, 26);
  });

  test('清单为准：已定稿才给播放地址，待片或残缺条目一律兜底', () {
    final m = {
      'lessons': [
        {
          'lessonNo': 1,
          'explain': {
            'status': '已定稿',
            'version': 2,
            'file': 'explain/chinese/g3a/u1-l1_A.v2.mp4',
            'captions': 'explain/chinese/g3a/u1-l1_A.v2.captions.json',
            'reviewedBy': '总监验收泳道',
            'reviewedAt': '2026-12-26T10:00:00',
          },
        },
        {
          'lessonNo': 2,
          'explain': {'status': '已定稿', 'version': 1, 'file': 'x.mp4'},
        },
        {
          'lessonNo': 3,
          'explain': {'status': '待片'},
        },
      ],
    };
    final out = parseChineseExplain(explainData, manifest: m);
    expect(out[1]!.playableClip, isNotNull);
    expect(out[2]!.playableClip, isNull);
    expect(out[3]!.playableClip, isNull);
    final real = parseChineseExplain(explainData, manifest: manifest);
    expect(real[1]!.playableClip, isNotNull);
  });

  test('清单里审核人一栏为空字符串的条目不放行', () {
    for (final bad in [
      {'reviewedBy': '', 'reviewedAt': chineseSelfCheckAt},
      {'reviewedBy': '  ', 'reviewedAt': chineseSelfCheckAt},
      {'reviewedBy': chineseSelfCheckMark, 'reviewedAt': ''},
      {'reviewedBy': chineseSelfCheckMark},
    ]) {
      final m = {
        'lessons': [
          {
            'lessonNo': 1,
            'explain': {
              'status': '已定稿',
              'version': 3,
              'file': 'ch/ch-u1-clip-01-00000000-v3.mp4',
              'captions': 'ch/ch-u1-clip-01-00000000-v3.vtt',
              ...bad,
            },
          },
        ],
      };
      expect(parseFilmManifest(m), isEmpty, reason: '$bad');
    }
  });

  test('决定 0095 第 4 条：26 课凭自查定稿放行，审核人一栏是固定标记字样', () {
    expect(chineseSelfCheckMark, '自查定稿，未经真人签字');
    final film = parseFilmManifest(manifest);
    expect(film.length, 26, reason: '26 课都已接入定稿讲解片');
    final real = parseChineseExplain(explainData, manifest: manifest);
    for (final l in lessons) {
      final no = l['lessonNo'] as int;
      final e = l['explain'] as Map<String, dynamic>;
      if (e['status'] != '已定稿') continue;
      expect(film[no], isNotNull, reason: '第 $no 课');
      expect(e['reviewedBy'], chineseSelfCheckMark, reason: '第 $no 课');
      expect(e['file'], startsWith('ch/'), reason: '第 $no 课');
      expect(
        e['captions'],
        (e['file'] as String).replaceAll(RegExp(r'\.mp4$'), '.vtt'),
        reason: '第 $no 课字幕与片子同名',
      );
      final clip = real[no]!.playableClip;
      expect(clip, isNotNull, reason: '第 $no 课');
      expect(clip!.reviewedBy, chineseSelfCheckMark, reason: '第 $no 课');
      expect(clip.videoPath, e['file'], reason: '第 $no 课');
    }
  });

  final unit1 = UnitLearn.fromJson(
    read('$testVolumeDir/chinese-learn-unit1.json'),
  );
  // 现在 26 课都已定稿，待片的样子用不套清单的讲解数据（即没有片时）来测。
  final explain = parseChineseExplain(explainData);

  for (final no in [1, 2, 3]) {
    testWidgets('第 $no 课学习页待片显示文字讲解兜底', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: LearnPage(
            lesson: unit1.forLesson(no)!,
            explain: explain[no],
            onComplete: () {},
          ),
        ),
      );
      await t.pump();
      expect(find.byKey(const ValueKey('learn-explain')), findsOneWidget);
      expect(find.byKey(const Key('explainTextFallback')), findsOneWidget);
    });
  }
}
