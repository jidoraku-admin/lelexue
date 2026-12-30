// MA-68 紧扣教材：每课教材知识点清单（docs/data/math-g3a-lesson-kp-map.json）覆盖校验。
// 1) catalog 每课的每个产品知识点必须在清单里：要么列入 points，要么列入 outOfScope
//    （超纲，须写移出行），不在清单里即报超纲；
// 2) points：页码非空，且与 math-g3-unit0N-knowledge-points.json 一致；
//    学页有对应要点（learn/unitNN.json 本课 keypoints 屏），练习有对应题（题库或应用题）；
// 3) gaps（教材有、产品没有知识点编码与题的新增点）与 outOfScope 必须写明对应的 WBS 行；
// 4) covers（挂注：教材有、已由某个 point 覆盖的内容）有 ref、页码、类别，引用学页时序号不越界，ref 全清单唯一。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _mapPath = '../../docs/data/math-g3a-lesson-kp-map.json';
const _base = 'assets/pep/g3a';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

String _p(int u) => u.toString().padLeft(2, '0');

Set<String> _itemKps(String path) {
  final s = <String>{};
  for (final i in _json(path)['items'] as List) {
    if (i.containsKey('knowledgePoint')) {
      s.add(i['knowledgePoint'] as String);
    }
    if (i.containsKey('knowledgePoints')) {
      s.addAll((i['knowledgePoints'] as List).cast<String>());
    }
  }
  return s;
}

void main() {
  final map = _json(_mapPath);
  final catalog = _json('$_base/catalog.json');
  final rowRe = RegExp(r'^MA-\d+$');

  test('清单覆盖 7 单元 40 课，课号、课名与 catalog 一致', () {
    final mu = map['units'] as List;
    final cu = catalog['units'] as List;
    expect(mu.length, cu.length);
    var total = 0;
    for (var i = 0; i < cu.length; i++) {
      expect(mu[i]['unit'], cu[i]['no']);
      final ml = mu[i]['lessons'] as List;
      final cl = cu[i]['lessons'] as List;
      expect(ml.length, cl.length, reason: '第 ${cu[i]['no']} 单元课数');
      for (var j = 0; j < cl.length; j++) {
        expect(ml[j]['lesson'], cl[j]['no']);
        expect(ml[j]['title'], cl[j]['title']);
        total++;
      }
    }
    expect(total, 40);
  });

  test('catalog 每课每个产品知识点都在清单内，不在清单内即超纲', () {
    final cu = catalog['units'] as List;
    final mu = map['units'] as List;
    for (var i = 0; i < cu.length; i++) {
      final u = cu[i]['no'] as int;
      final cl = cu[i]['lessons'] as List;
      final ml = mu[i]['lessons'] as List;
      for (var j = 0; j < cl.length; j++) {
        final listed = <String>[
          for (final p in ml[j]['points'] as List) p['kp'] as String,
          for (final o in ml[j]['outOfScope'] as List) o['kp'] as String,
        ];
        final expected = [
          for (final k in (cl[j]['kps'] as List))
            'math.g3.v1.u${_p(u)}.$k',
        ];
        expect(listed.toSet(), expected.toSet(),
            reason: '第 $u 单元第 ${j + 1} 课：产品知识点与清单不一致（超纲或漏列）');
        expect(listed.length, expected.length, reason: '知识点重复列入');
      }
    }
  });

  test('每个对得上教材的知识点：页码一致，学页有要点，练习有题', () {
    final mu = map['units'] as List;
    for (final u in mu) {
      final n = u['unit'] as int;
      final doc = _json('../../docs/data/math-g3-unit${_p(n)}-knowledge-points.json');
      final pages = <String, String>{};
      for (final kp in (doc['units'] as Map).values.first as List) {
        final pg = kp['pages'] ?? '';
        pages[kp['id'] as String] = pg is List ? pg.join('、') : pg as String;
      }
      final learn = _json('$_base/learn/unit${_p(n)}.json');
      final cu = (catalog['units'] as List).firstWhere((c) => c['no'] == n);
      final kps = <String>{
        ..._itemKps(cu['dataFile'].toString().replaceFirst('assets/', 'assets/')),
        ..._itemKps(cu['applyDataFile'] as String),
      };
      for (final les in u['lessons'] as List) {
        for (final p in les['points'] as List) {
          final id = p['kp'] as String;
          final where = '$id（第 $n 单元第 ${les['lesson']} 课）';
          expect((p['pages'] as String).isNotEmpty, true, reason: '$where 缺页码');
          expect(p['pages'], pages[id], reason: '$where 页码与知识点清单不一致');
          expect(kps.contains(id), true, reason: '$where 练习没有题');
          final ref = p['learn'] as Map;
          final lesson = (learn['lessons'] as List)
              .firstWhere((l) => l['lessonId'] == ref['lessonId']);
          final screen = (lesson['screens'] as List)
              .firstWhere((s) => s['type'] == 'keypoints');
          final kpts = screen['keyPoints'] as List;
          final idx = (ref['keyPoints'] as List).cast<int>();
          expect(idx.isNotEmpty, true, reason: '$where 学页没有对应要点');
          for (final k in idx) {
            expect(k >= 0 && k < kpts.length, true, reason: '$where 要点序号越界');
          }
        }
      }
    }
  });

  test('挂注：写明 ref、页码、类别，学页引用有效，ref 不重复', () {
    final refs = <String>{};
    for (final u in map['units'] as List) {
      final n = u['unit'] as int;
      final learn = _json('$_base/learn/unit${_p(n)}.json');
      for (final les in u['lessons'] as List) {
        for (final p in les['points'] as List) {
          for (final c in (p['covers'] as List?) ?? const []) {
            final ref = c['ref'] as String;
            expect(refs.add(ref), true, reason: '$ref 重复');
            expect((c['pages'] as String).isNotEmpty, true, reason: '$ref 缺页码');
            expect(['A', 'C'].contains(c['cls']), true, reason: '$ref 类别应为 A 或 C');
            final ref2 = c['learn'] as Map?;
            if (ref2 != null) {
              final lesson = (learn['lessons'] as List)
                  .firstWhere((l) => l['lessonId'] == ref2['lessonId']);
              final screen = (lesson['screens'] as List)
                  .firstWhere((s) => s['type'] == 'keypoints');
              final len = (screen['keyPoints'] as List).length;
              for (final k in (ref2['keyPoints'] as List).cast<int>()) {
                expect(k >= 0 && k < len, true, reason: '$ref 学页要点序号越界');
              }
            }
          }
        }
        for (final g in les['gaps'] as List) {
          expect(refs.add(g['ref'] as String), true, reason: '${g['ref']} 与挂注重复');
        }
      }
    }
  });

  test('新增点（gaps）与超纲项都写明对应 WBS 行', () {
    var gaps = 0;
    var oos = 0;
    for (final u in map['units'] as List) {
      for (final les in u['lessons'] as List) {
        for (final g in les['gaps'] as List) {
          expect(rowRe.hasMatch(g['fixRow'] as String), true, reason: '${g['ref']} 缺补行');
          expect((g['pages'] as String).isNotEmpty, true);
          expect(['A', 'C'].contains(g['cls']), true, reason: '${g['ref']} 类别应为 A 或 C');
          expect((g['status'] as String).isNotEmpty, true, reason: '${g['ref']} 缺状态说明');
          gaps++;
        }
        for (final o in les['outOfScope'] as List) {
          expect(rowRe.hasMatch(o['removeRow'] as String), true, reason: '${o['kp']} 缺移出行');
          oos++;
        }
      }
    }
    // MA-216 复核后基线：原 28 条过时 gaps 已并入 points[].covers 挂注；
    // 现存 gaps 为教材有而产品没有知识点编码的新增点（11 项），补齐后应逐项移入 points/covers（MA-220 已补 3.15～3.17，MA-221、MA-222 补齐，C 类 3.15、4.13、5.12 只带到并入 covers，剩 0 项）。
    expect(gaps, 0);
    expect(oos, 0);
  });

  test('教材页码在 1–103 之内', () {
    final re = RegExp(r'\d+');
    for (final u in map['units'] as List) {
      for (final les in u['lessons'] as List) {
        final all = [
          for (final p in les['points'] as List) p['pages'] as String,
          for (final p in les['points'] as List)
            for (final c in (p['covers'] as List?) ?? const [])
              c['pages'] as String,
          for (final g in les['gaps'] as List) g['pages'] as String,
        ];
        for (final s in all) {
          for (final m in re.allMatches(s)) {
            final v = int.parse(m.group(0)!);
            expect(v >= 1 && v <= 103, true, reason: '页码 $v 越界');
          }
        }
      }
    }
  });
}
