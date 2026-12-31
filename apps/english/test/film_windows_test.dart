import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_page.dart';
import 'package:shared/explain/explain_all.dart';

/// 2026-12-31 按字幕和抽帧核过的讲解片窗口：u1-a 有第二段，u1-b 带上「I'm / My name is」，
/// u4-b 读到 give us，u5-b 读到 Be careful!。
void main() {
  final manifest = jsonDecode(
    File('assets/data/pep/film_manifest.json').readAsStringSync(),
  );

  ExplainLesson lesson(String id) => applyFilmManifest(
    ExplainLesson(
      lessonId: id,
      title: id,
      script: const ExplainScript(what: 'a', why: 'b', demo: 'c'),
    ),
    manifest,
  );

  ExplainClip clip(String id) => lesson(id).clips.single;

  test('u1-a：第一段 0–74.57，后面接第二段 96.57–134.3（身体部位、指令、Bye）', () {
    final c = clip('u1-a');
    expect(c.start, Duration.zero);
    expect(c.end, const Duration(milliseconds: 74570));
    expect(c.more.length, 1);
    expect(c.more.single.start, const Duration(milliseconds: 96570));
    expect(c.more.single.end, const Duration(milliseconds: 134300));
  });

  test('u1-b 起点 54.7；u4-b 终点 215.58；u5-b 终点 227.67；没写多段的课 more 为空', () {
    expect(clip('u1-b').start, const Duration(milliseconds: 54700));
    expect(clip('u4-b').end, const Duration(milliseconds: 215580));
    expect(clip('u5-b').end, const Duration(milliseconds: 227670));
    expect(clip('u2-a').more, isEmpty);
  });

  test('每课窗口起点早于终点，多段不重叠', () {
    for (final l in (manifest['lessons'] as List)) {
      final c = clip(l['lessonId'] as String);
      expect(c.end! > c.start!, isTrue, reason: l['lessonId']);
      var prev = c.end!;
      for (final m in c.more) {
        expect(m.start >= prev, isTrue, reason: l['lessonId']);
        expect(m.end > m.start, isTrue);
        prev = m.end;
      }
    }
  });
}
