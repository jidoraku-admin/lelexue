import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-66-d：第 6、7、8 单元学习数据校验（口径同 CH-66-c，CH-RV-92 定稿）。
void main() {
  final chars = jsonDecode(
    File('$testDocsDataDir/chinese-g3a-unit-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final units = (chars['units'] as List).cast<Map<String, dynamic>>();

  for (final u in [6, 7, 8]) {
    final learn = jsonDecode(
      File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final unit = units[u - 1];
    final lessonChars = <int, Set<String>>{
      for (final l in (unit['lessons'] as List).cast<Map<String, dynamic>>())
        l['lesson'] as int: {
          ...((l['headerChars'] as List?) ?? const []).cast<String>(),
          ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
        },
    };
    final lessons = (learn['lessons'] as List).cast<Map<String, dynamic>>();

    group('第 $u 单元', () {
      test('文件头有 source 与 authored_by，单元号正确', () {
        expect((learn['source'] as String).isNotEmpty, isTrue);
        expect(['ai', 'human'], contains(learn['authored_by']));
        expect(learn['unit'], u);
      });

      test('每课都有学习数据', () {
        expect([
          for (final l in lessons) l['lesson'],
        ], lessonChars.keys.toList());
      });

      for (final l in lessons) {
        final no = l['lesson'] as int;
        group('第 $no 课', () {
          final screens = (l['screens'] as List).cast<Map<String, dynamic>>();
          final points = (l['keyPoints'] as List).cast<String>();
          test('屏数 4～6（字卡超过 10 个的课每多 5 字可多 1 屏），首屏导读，含小检查', () {
            final cardCount = (l['charCards'] as Map).length;
            final extra = cardCount > 10 ? ((cardCount - 10) + 4) ~/ 5 : 0;
            // 古诗课每首诗一屏（带成片片段的屏，CH-272）可多出相应屏数。
            final poems = screens.where((s) => s['film'] != null).length;
            expect(screens.length, inInclusiveRange(4, 6 + extra + poems));
            expect(screens.first['type'], 'intro');
            expect(screens.any((s) => s['type'] == 'check'), isTrue);
          });
          test('要点 3～5 条，每条不超过 30 字', () {
            expect(points.length, inInclusiveRange(3, 5));
            for (final p in points) {
              expect(p.runes.length, lessThanOrEqualTo(30), reason: p);
            }
          });
          test('字屏不超 5 字，引用字都在本课字表内', () {
            for (final s in screens) {
              final cs = ((s['chars'] as List?) ?? const []).cast<String>();
              if (s['type'] == 'char') {
                expect(cs.length, inInclusiveRange(1, 5));
              }
              for (final c in cs) {
                expect(lessonChars[no], contains(c), reason: '第 $no 课 $c');
              }
            }
          });
          test('小检查答案下标与回放屏有效', () {
            for (final s in screens.where((s) => s['type'] == 'check')) {
              final o = s['options'] as List;
              expect(
                s['answerIndex'] as int,
                inInclusiveRange(0, o.length - 1),
              );
              expect(
                s['replayScreen'] as int,
                inInclusiveRange(0, screens.length - 1),
              );
            }
          });
        });
      }
    });
  }
}
