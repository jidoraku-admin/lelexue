// PH-IN-45 紧扣教材：每节教材知识点清单（docs/data/physics-g8a-lesson-kp-map.json）覆盖校验，合并门槛。
// 1) 6 章 28 节，章节号、课名与 catalog.json 一致，共 191 个知识点（主线 148、拓展 43）；
// 2) 已覆盖的主线点：页码非空、PDF 页 = 书内页 + 7，学页有对应内容，题库至少 2 道题，且题 id 真实存在；
// 3) 缺口（教材主线有、产品没有或证据不足）与超纲项都写明对应 WBS 行；缺口数只许减少；
// 4) 每节主线知识点至少有一个已覆盖点（至少一处学页加两题）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _mapPath = '../../docs/data/physics-g8a-lesson-kp-map.json';
const _base = 'assets/pep/g8a';

dynamic _json(String path) => jsonDecode(File(path).readAsStringSync());

/// 题库中所有题的 id（boss/review 的 id，应用关与概念关的 `<关卡 id>#序号`）。
Set<String> _allQuestionIds() {
  final ids = <String>{};
  for (final f in Directory('$_base/data').listSync().whereType<File>()) {
    final name = f.path.split('/').last;
    if (!RegExp(r'^ch0\d').hasMatch(name) || !name.endsWith('.json')) continue;
    final d = _json(f.path);
    if (d is! Map) continue;
    if (d['items'] is List) {
      for (final q in d['items'] as List) {
        if (q is Map && q['stem'] != null) ids.add(q['id'] as String);
      }
    } else if (d['questions'] is List && d['bank'] == null) {
      final n = (d['questions'] as List).length;
      for (var i = 1; i <= n; i++) {
        ids.add('${d['id']}#$i');
      }
    }
  }
  return ids;
}

void main() {
  final map = _json(_mapPath) as Map<String, dynamic>;
  final catalog = _json('$_base/data/catalog.json') as Map<String, dynamic>;
  final rowRe = RegExp(r'^PH-IN-\d+$');
  final chapters = map['chapters'] as List;

  test('清单覆盖 6 章 28 节，章节号与课名与 catalog 一致，共 191 点', () {
    final units = catalog['units'] as List;
    expect(chapters.length, units.length);
    var lessons = 0;
    var points = 0;
    for (var i = 0; i < units.length; i++) {
      expect(chapters[i]['chapter'], i + 1);
      final cl = units[i]['lessons'] as List;
      final ml = chapters[i]['lessons'] as List;
      expect(ml.length, cl.length, reason: '第 ${i + 1} 章课数');
      for (var j = 0; j < cl.length; j++) {
        expect(ml[j]['lesson'], j + 1);
        expect(ml[j]['title'], cl[j]['title']);
        lessons++;
        points += (ml[j]['points'] as List).length +
            (ml[j]['gaps'] as List).length +
            (ml[j]['extension'] as List).length;
      }
    }
    expect(lessons, 28);
    expect(points, 191);
    final c = map['counts'] as Map;
    expect(c['main'], 148);
    expect(c['ext'], 43);
  });

  test('已覆盖的主线点：页码双写，学页有内容，至少 2 道真实存在的题', () {
    final ids = _allQuestionIds();
    final pageRe = RegExp(r'^\d+(–\d+)?(、\d+(–\d+)?)*$');
    for (final ch in chapters) {
      final learn = _json('$_base/learn/ch0${ch['chapter']}.json') as Map;
      for (final les in ch['lessons'] as List) {
        final where = '第 ${ch['chapter']} 章第 ${les['lesson']} 节';
        final learnLesson = (learn['lessons'] as List)
            .firstWhere((l) => l['lessonId'] == les['learnLessonId']);
        final screens = learnLesson['screens'] as List;
        final kpScreen = screens.firstWhere((s) => s['type'] == 'keypoints');
        final kpLen = (kpScreen['keyPoints'] as List).length;
        for (final p in les['points'] as List) {
          final r = '${p['ref']}（$where）';
          expect(pageRe.hasMatch(p['pages'] as String), true, reason: '$r 页码格式');
          expect((p['pdfPages'] as String).isNotEmpty, true, reason: '$r 缺 PDF 页');
          final book = RegExp(r'\d+').allMatches(p['pages'] as String).map((m) => int.parse(m.group(0)!));
          final pdf = RegExp(r'\d+').allMatches(p['pdfPages'] as String).map((m) => int.parse(m.group(0)!));
          expect(pdf.toList(), book.map((x) => x + 7).toList(), reason: '$r PDF 页应为书内页 + 7');
          final ref = p['learn'] as Map;
          expect(ref['lessonId'], les['learnLessonId']);
          final kps = (ref['keyPoints'] as List).cast<int>();
          final scs = (ref['screens'] as List).cast<int>();
          expect(kps.isNotEmpty || scs.isNotEmpty, true, reason: '$r 学页没有对应内容');
          for (final k in kps) {
            expect(k >= 0 && k < kpLen, true, reason: '$r 要点序号越界');
          }
          for (final s in scs) {
            expect(s >= 0 && s < screens.length, true, reason: '$r 学页屏序号越界');
          }
          final qs = (p['questions'] as List).cast<String>();
          expect(p['questionCount'] >= 2, true, reason: '$r 题少于 2 道');
          expect(qs.length >= 2, true, reason: '$r 题少于 2 道');
          for (final q in qs) {
            expect(ids.contains(q), true, reason: '$r 题 $q 不存在');
          }
        }
      }
    }
  });

  test('每节至少有一个已覆盖的主线点；缺口与超纲项都写明 WBS 行', () {
    var gaps = 0;
    for (final ch in chapters) {
      for (final les in ch['lessons'] as List) {
        expect((les['points'] as List).isNotEmpty, true,
            reason: '第 ${ch['chapter']} 章第 ${les['lesson']} 节没有已覆盖的主线点');
        for (final g in les['gaps'] as List) {
          expect(rowRe.hasMatch(g['fixRow'] as String), true, reason: '${g['ref']} 缺补行');
          expect((g['pages'] as String).isNotEmpty, true);
          expect((g['pdfPages'] as String).isNotEmpty, true);
          gaps++;
        }
      }
    }
    for (final o in map['outOfScope'] as List) {
      expect(rowRe.hasMatch(o['removeRow'] as String), true, reason: '${o['item']} 缺移出行');
    }
    // 基线：补行 PH-IN-49/50 补完后这里应降到 0，只许减少、不许增加。
    expect(gaps <= 48, true, reason: '缺口数 $gaps 超过基线 48');
  });

  test('教材页码在 1–170 之内（书内页 ≤ 163）', () {
    final re = RegExp(r'\d+');
    for (final ch in chapters) {
      for (final les in ch['lessons'] as List) {
        final all = [
          for (final p in les['points'] as List) p['pages'] as String,
          for (final g in les['gaps'] as List) g['pages'] as String,
          for (final e in les['extension'] as List) e['pages'] as String,
        ];
        for (final s in all) {
          for (final m in re.allMatches(s)) {
            final v = int.parse(m.group(0)!);
            expect(v >= 1 && v <= 163, true, reason: '页码 $s 越界');
          }
        }
      }
    }
  });
}
