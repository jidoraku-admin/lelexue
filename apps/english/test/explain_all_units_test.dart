import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_screens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/explain/explain_all.dart';

void main() {
  final m = ExplainManifest.tryFromJson(
    jsonDecode(File('assets/data/pep/explain_manifest.json').readAsStringSync()),
  )!;

  test('全部课每屏有配图（纯文字屏 0），只有主题图标的屏列待补', () {
    final pending = <String>[];
    for (final l in m.lessons) {
      for (final s in l.script.sections) {
        final v = explainLessonVisual(l, s.value, Icons.menu_book);
        expect(v.icons, isNotEmpty, reason: '${l.lessonId} ${s.key}');
        if (v.words.isEmpty) pending.add('${l.lessonId}/${s.key}');
      }
    }
    // ignore: avoid_print
    print('待补专门配图（仅主题图标）${pending.length} 屏：${pending.join("、")}');
  });
}
