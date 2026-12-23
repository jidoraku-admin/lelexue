// C-IN-41 CI 校验：知识点清单结构、教材不存在的实验号、source 引用编号；
// C-IN-60（部分）：缺口上限收为 0，每点 product.learn 与 product.quiz 必须为 true。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 缺口上限：已补齐，固定为 0。
const int _gapCeiling = 0;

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

  test('每个知识点 product.learn 与 product.quiz 均为 true', () {
    final gaps = kps.where((k) {
      final p = k['product'] as Map<String, dynamic>;
      return !(p['learn'] == true && p['quiz'] == true);
    }).length;
    expect(gaps, equals(_gapCeiling));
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
