// 5-1 接上「过两点只能画一条直线」那段（原在 5-2 末尾）：一课多段。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/film_manifest.dart';
import 'package:shared/explain/explain_all.dart';

void main() {
  test('5-1 有第二段，5-2 在该段前结束，三段首尾相接不丢不重', () {
    final raw = jsonDecode(
      File('assets/pep/g3a/learn/film_manifest.json').readAsStringSync(),
    );
    final lessons = {
      for (final u in raw['units'] as List)
        for (final l in u['lessons'] as List)
          l['lessonId'] as String: l['explainFilm'] as Map<String, dynamic>,
    };
    ExplainClip clip(String id) {
      final lesson = ExplainLesson(
        lessonId: id,
        title: 't',
        script: const ExplainScript(what: 'a', why: 'b', demo: 'c'),
        demo: null,
        clips: const [],
      );
      return applyFilmEntry(lesson, lessons[id]).clips.single;
    }

    final l1 = clip('math.g3.v1.u05.l01');
    final l2 = clip('math.g3.v1.u05.l02');
    final l3 = clip('math.g3.v1.u05.l03');
    expect(l1.more, hasLength(1));
    expect(l1.more.single.start, l2.end);
    expect(l1.more.single.end, l3.start);
    expect(l2.start, l1.end);
  });
}
