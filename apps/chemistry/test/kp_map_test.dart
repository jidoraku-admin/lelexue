// C-IN-41 CI 校验：知识点清单结构、教材不存在的实验号、source 引用编号；
// 缺学页/题库的缺口数只许减少（棘轮），C-IN-57 起每点须 ≥1 学＋≥2 题，仅余 C-IN-55 待补的 2 点。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 当前缺口上限（scripts/chemistry/check_kp_map.py 警告里「缺学页或题库」条数）。
const int _gapCeiling = 2; // KP-127、KP-177，C-IN-55 补齐后改 0

void main() {
  final kpFile = File('../../docs/data/chemistry-g9a-kp-map.json');
  final kp = jsonDecode(kpFile.readAsStringSync()) as Map<String, dynamic>;
  final lessons = (kp['lessons'] as List).cast<Map<String, dynamic>>();
  final kps = <Map<String, dynamic>>[];
  for (final l in lessons) {
    kps.addAll((l['kps'] as List).cast<Map<String, dynamic>>());
  }

  test('kp id 唯一且 kp_count 一致', () {
    final ids = kps.map((k) => k['id']).toSet();
    expect(ids.length, kps.length);
    expect(kp['kp_count'], kps.length);
  });

  test('缺学页或题库的知识点数不增加', () {
    final gaps = kps.where((k) {
      final p = k['product'] as Map<String, dynamic>;
      return !(p['learn'] == true && p['quiz'] == true);
    }).length;
    expect(gaps, lessThanOrEqualTo(_gapCeiling));
  });

  final exps = (kp['experiments'] as List)
      .map((e) => (e as Map<String, dynamic>)['name'] as String)
      .toSet();

  test('清单不含教材没有的实验号 2-6/3-4/7-6', () {
    for (final bad in ['实验2-6', '实验3-4', '实验7-6']) {
      expect(exps.contains(bad), isFalse, reason: bad);
    }
  });

  test('玩法与题的 source 只引用教材存在的实验编号', () {
    final pat = RegExp(r'实验活动\s?\d|实验\s?\d-\d');
    final errors = <String>[];
    void walk(Object? o, String f) {
      if (o is Map) {
        o.forEach((k, v) {
          if (k == 'source' && v is String) {
            for (final m in pat.allMatches(v)) {
              final s = m.group(0)!.replaceAll(' ', '');
              if (!exps.contains(s)) errors.add('$f source 引用教材没有的 $s');
            }
          }
          walk(v, f);
        });
      } else if (o is List) {
        for (final x in o) {
          walk(x, f);
        }
      }
    }

    for (final e in Directory('assets/rj/g9a').listSync(recursive: true)) {
      if (e is File && e.path.endsWith('.json')) {
        walk(jsonDecode(e.readAsStringSync()), e.path);
      }
    }
    expect(errors, isEmpty);
  });
}
