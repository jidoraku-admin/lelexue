import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// MA-113：数学成片清单（docs/data/math-film-manifest.json）数据测试。
void main() {
  final film = jsonDecode(
    File('../../docs/data/math-film-manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final explain = jsonDecode(
    File('assets/pep/g3a/learn/explain_manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final units = (film['units'] as List).cast<Map<String, dynamic>>();

  final finalFile = RegExp(r'-(v[1-9][0-9]*|[0-9a-f]{8})\.mp4$');

  void checkEntry(Map<String, dynamic> e, String who) {
    final status = e['status'];
    expect(['已定稿', '待片'], contains(status), reason: who);
    if (status == '已定稿') {
      final v = e['version'];
      final file = e['file'];
      expect(v is int && v > 0, isTrue, reason: '$who 版本号');
      expect(file is String && finalFile.hasMatch(file), isTrue,
          reason: '$who 文件名须带版本或哈希');
      if (file is String && finalFile.firstMatch(file)!.group(1)!.startsWith('v')) {
        expect(file, endsWith('-v$v.mp4'), reason: '$who 文件名版本与 version 一致');
      }
      final sub = e['subtitle'];
      expect(sub is String && RegExp(r'\.(vtt|srt)$').hasMatch(sub), isTrue,
          reason: '$who 字幕');
    } else {
      expect(e['version'], isNull, reason: '$who 待片不得写版本');
      expect(e['file'], isNull, reason: '$who 待片不得写文件');
      expect(e['subtitle'], isNull, reason: '$who 待片不得写字幕');
    }
  }

  // 决定 0095：可选起止秒数（一部单元片挂到多课时，本课只放这一段；没填就从头放）。
  // 只能写在已定稿条目上，0 ≤ startSec < endSec。
  void checkRange(String where, Map<String, dynamic> e) {
    final s = e['startSec'], t = e['endSec'];
    if (s == null && t == null) return;
    expect(e['status'], '已定稿', reason: '$where 待片不得写起止');
    expect(s is num && s >= 0, isTrue, reason: '$where startSec');
    expect(t is num && s is num && t > s, isTrue,
        reason: '$where endSec 须大于 startSec');
  }

  test('清单覆盖每一课，且与讲解清单课次一致', () {
    final ids = <String>[
      for (final u in units)
        for (final l in (u['lessons'] as List)) (l as Map)['lessonId'] as String
    ];
    final expected = [
      for (final l in (explain['lessons'] as List)) (l as Map)['lessonId'] as String
    ];
    expect(ids.toSet().length, ids.length, reason: '课次不重复');
    expect(ids.toSet(), expected.toSet());
    expect(ids.length, 40);
  });

  test('每个条目状态合法：已定稿须带版本文件名与字幕，待片不假装已有', () {
    for (final u in units) {
      checkEntry(u['storyFilm'] as Map<String, dynamic>, '第${u['unitNo']}单元故事片');
      for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>()) {
        checkEntry(l['explainFilm'] as Map<String, dynamic>, '${l['lessonId']} 讲解片');
        checkRange('${l['lessonId']} 讲解片', l['explainFilm'] as Map<String, dynamic>);
      }
      // 决定 0095：单元级条目（不属于某一课的整部片），可无
      for (final f in (u['unitFilms'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        final who = '第${u['unitNo']}单元 ${f['title']}';
        expect((f['title'] as String? ?? '').isNotEmpty, isTrue, reason: '$who 片名');
        checkEntry(f['film'] as Map<String, dynamic>, who);
        checkRange(who, f['film'] as Map<String, dynamic>);
      }
    }
  });
  test('起止秒数检查能识别不合规条目（决定 0095）', () {
    expect(() => checkRange('x', {'status': '待片', 'startSec': 1, 'endSec': 2}),
        throwsA(isA<TestFailure>()));
    expect(() => checkRange('x', {'status': '已定稿', 'startSec': 5, 'endSec': 5}),
        throwsA(isA<TestFailure>()));
    checkRange('x', {'status': '已定稿', 'startSec': 0, 'endSec': 12.5});
    checkRange('x', {'status': '待片'});
  });


  test('检查规则能识别不合规条目', () {
    expect(
      () => checkEntry({'status': '已定稿', 'version': 1, 'file': 'a.mp4', 'subtitle': 'a.vtt'}, 'x'),
      throwsA(isA<TestFailure>()),
    );
    expect(
      () => checkEntry({'status': '待片', 'version': 1, 'file': null, 'subtitle': null}, 'x'),
      throwsA(isA<TestFailure>()),
    );
    checkEntry({'status': '已定稿', 'version': 2, 'file': 'l01-v2.mp4', 'subtitle': 'l01-v2.vtt'}, 'x');
  });

  test('输出已接入/待片课次清单', () {
    final done = <String>[];
    final pending = <String>[];
    for (final u in units) {
      for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>()) {
        final s = (l['explainFilm'] as Map)['status'];
        (s == '已定稿' ? done : pending).add(l['lessonId'] as String);
      }
    }
    // ignore: avoid_print
    print('已接入 ${done.length} 课：$done\n待片 ${pending.length} 课：$pending');
    expect(done.length + pending.length, 40);
  });
}
