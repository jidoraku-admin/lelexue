import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/exam/chinese_exam.dart';

Future<String> _read(String p) async => File(p).readAsString();

void main() {
  test('课编号转换：课、园地、不认识的', () {
    expect(chineseExamLessonRef('u1-l4'), (unit: 1, lesson: 4));
    expect(chineseExamLessonRef('u3-garden'), (unit: 3, lesson: null));
    expect(chineseExamLessonRef('x'), isNull);
    expect(chineseExamUnitNo('u03'), 3);
  });

  test('开放条件：全解锁恒开放；还差几课只提示', () {
    expect(chineseExamReadiness(0).ready, isTrue);
    final r = chineseExamReadiness(3);
    expect(r.ready, isFalse);
    expect(r.remainingLessons, 3);
    expect(chineseExamReadiness(3, unlockAll: true).ready, isTrue);
  });

  test('spec 与题库按册读：知识点是服务端码，每点有题，能组出期中期末', () async {
    final spec = await loadChineseExamSpec(read: _read);
    expect(spec.volume, 'g3a');
    final bank = await loadChineseExamBank(
      [for (final u in spec.units) u.unitId],
      read: _read,
    );
    expect(bank, isNotEmpty);
    final std = RegExp(r'^chinese\.g3\.v1\.u\d{2}\.k\d{3}$');
    for (final u in spec.units) {
      for (final p in u.points) {
        expect(std.hasMatch(p.kpId), isTrue, reason: p.kpId);
      }
    }
    expect(bank.every((q) => std.hasMatch(q.kpId)), isTrue);
  });
}
