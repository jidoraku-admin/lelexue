import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/kp_codes.dart';

void main() {
  final codes = KpCodes.fromJson(
    jsonDecode(File('assets/data/pep/kp-idmap.json').readAsStringSync())
        as Map<String, dynamic>,
    jsonDecode(File('assets/data/pep/kp-terms.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final kp = jsonDecode(
    File('../../docs/data/english-pep-g3a-lesson-kp-map.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  test('kp-map 全部点（含 backMatter）都有编码且无重复，格式合法', () {
    final ids = [
      for (final u in kp['units'] as List)
        for (final p in u['parts'] as List)
          for (final q in p['points'] as List) q['id'] as String,
    ];
    final backIds = [
      for (final b in kp['backMatter'] as List) b['id'] as String,
    ];
    ids.addAll(backIds);
    expect(ids.length, 111);
    final byPoint = {for (final p in codes.points) p.point: p.code};
    for (final id in ids) {
      expect(byPoint[id], isNotNull, reason: id);
    }
    expect(byPoint.values.toSet().length, byPoint.length, reason: '编码重复');
    for (final c in byPoint.values) {
      expect(RegExp(r'^english\.g3\.v1\.u0[1-6]\.k\d{3}$').hasMatch(c), isTrue);
    }
  });

  List<String> texts() {
    final out = <String>[];
    for (var n = 1; n <= 6; n++) {
      final u = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final w in (u['words'] as List? ?? [])) {
        out.add('u0$n|${(w as Map)['en']}');
      }
    }
    final st = jsonDecode(
      File('assets/data/pep/sentence_tap.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (st['units'] as Map).forEach((k, v) {
      final n = RegExp(r'\d+').firstMatch(k as String)!.group(0)!;
      for (final i in (v['items'] as List)) {
        out.add('u0$n|${(i as Map)['en']}');
      }
    });
    final dp = jsonDecode(
      File('assets/data/pep/dialogue_play.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (dp['units'] as Map).forEach((k, v) {
      final n = RegExp(r'\d+').firstMatch(k as String)!.group(0)!;
      for (final sc in (v['scenes'] as List)) {
        for (final st in (sc['steps'] as List)) {
          for (final c in (st['choices'] as List)) {
            if (c['correct'] == true) out.add('u0$n|${c['text']}');
          }
        }
      }
    });
    final mc = jsonDecode(
      File('assets/data/pep/match_clear.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (mc['units'] as Map).forEach((k, v) {
      final n = RegExp(r'\d+').firstMatch(k as String)!.group(0)!;
      for (final pr in (v['pairs'] as List)) {
        out.add('u0$n|${pr['en']}');
      }
    });
    return out;
  }

  test('游戏词句覆盖率', () {
    final miss = <String>[];
    final all = texts();
    for (final t in all) {
      final p = t.split('|');
      if (codes.codeOf(p[1], unit: p[0]) == null) miss.add(t);
    }
    // ignore: avoid_print
    print('覆盖 ${all.length - miss.length}/${all.length}；未覆盖：$miss');
    expect(miss, isEmpty);
  });
}
