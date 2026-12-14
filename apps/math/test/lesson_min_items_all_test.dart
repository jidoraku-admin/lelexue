// MA-43-b：用课表 mathLessonManifest 对全部 7 单元校验每课题量（MA-43-a 第 7 节验收线）。
// 观察选择、应用题：有题的课合计 ≥5，且该课每个有题知识点 ≥3。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

Map<String, int> _count(String path) {
  final m = <String, int>{};
  for (final i in jsonDecode(File(path).readAsStringSync())['items'] as List) {
    final kp = i.containsKey('knowledgePoint')
        ? i['knowledgePoint'] as String
        : (i['knowledgePoints'] as List).first as String;
    m[kp] = (m[kp] ?? 0) + 1;
  }
  return m;
}

void main() {
  for (final u in mathUnitManifest) {
    for (final (label, f) in [
      ('观察选择', u.dataFile),
      ('应用题', u.applyDataFile),
    ]) {
      if (f == null) continue;
      test('第 ${u.unitNo} 单元$label：每课 ≥5，每个有题知识点 ≥3', () {
        final c = _count(f);
        for (final l in lessonsOfUnit(u.unitNo)) {
          final have = l.kpIds.where(c.containsKey).toList();
          if (have.isEmpty) continue;
          final total = have.fold<int>(0, (s, k) => s + c[k]!);
          expect(
            total,
            greaterThanOrEqualTo(5),
            reason: 'u${u.unitNo} 第 ${l.lessonNo} 课 $label',
          );
          for (final k in have) {
            expect(c[k]!, greaterThanOrEqualTo(3), reason: k);
          }
        }
      });
    }
  }
}
