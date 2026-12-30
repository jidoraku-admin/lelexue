// PH-IN-45 / PH-IN-59 紧扣教材：每节教材知识点清单（docs/data/physics-g8a-lesson-kp-map.json）覆盖校验，合并门槛。
// 口径（0085、0087）：逐点实测，不信自填字段。
// 1) 6 章 28 节，章节号、课名与 catalog.json 一致，共 206 个知识点（主线 153、拓展 53；2026-12-30 按教材复核改定稿：
//    新增 13 个了解点并拆出 2.1.9，1.3.4、1.4.2、5.4.3、6.1.7 改主线），其中已覆盖 192、缺口 14；PH-IN-201～204 补齐后已覆盖 206、缺口 0；
// 2) 已覆盖点：页码非空、PDF 页 = 书内页 + 7，学页有对应内容；主线至少 2 道题，拓展点（kind=extension）至少 1 道题，题 id 真实存在；
// 3) 缺口与超纲项都写明对应 WBS 行；缺口数只许减少（基线 14，均为复核新增点，补行 PH-IN-200）；
// 4) 每节至少有一个已覆盖点；
// 5) 复习库近重复题检查：同一复习库内题干加选项、或仅题干的字符二元组 Dice 相似度 >= 0.75 视为同题多写，不许有。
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

// 例外清单（仅题干口径）：题干同一句式、但考不同概念的题对（长度/时间、晶体/蒸发/沸腾、凸/凹透镜、求 m/求 V），答案与选项各不相同。
const _stemTemplateOk = <String>{
  'ch01:i897|i898',
  'ch03:i804|i813',
  'ch03:i804|i829',
  'ch03:i813|i829',
  'ch05:i701|i704',
  'ch06:i731|i732',
};

void main() {
  final map = _json(_mapPath) as Map<String, dynamic>;
  final catalog = _json('$_base/data/catalog.json') as Map<String, dynamic>;
  final rowRe = RegExp(r'^PH-IN-\d+$');
  final chapters = map['chapters'] as List;

  test('清单覆盖 6 章 28 节，章节号与课名与 catalog 一致，共 206 点（已覆盖 206、缺口 0）', () {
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
        points += (ml[j]['points'] as List).length + (ml[j]['gaps'] as List).length;
      }
    }
    expect(lessons, 28);
    expect(points, 206);
    final c = map['counts'] as Map;
    expect(c['points'], 206);
    expect(c['main'], 153);
    expect(c['ext'], 53);
    expect(c['covered'], 206);
    expect(c['gaps'], 0);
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
          final need = p['kind'] == 'extension' ? 1 : 2;
          expect(p['questionCount'] >= need, true, reason: '$r 题少于 $need 道');
          expect(qs.length >= need, true, reason: '$r 题少于 $need 道');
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
    // 基线（2026-12-30 教材复核新增 14 处：拓展 13、主线 1，补行 PH-IN-200）；PH-IN-201～204 补齐后为 0，不许回退。
    expect(gaps, 0, reason: '缺口数 $gaps，PH-IN-201～204 已补齐，不得回退');
  });

  test('教材页码在 1–170 之内（书内页 ≤ 163）', () {
    final re = RegExp(r'\d+');
    for (final ch in chapters) {
      for (final les in ch['lessons'] as List) {
        final all = [
          for (final p in les['points'] as List) p['pages'] as String,
          for (final g in les['gaps'] as List) g['pages'] as String,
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

  test('全部题库 id 全局唯一（boss 与 review 不再同名，PH-IN-66）', () {
    final seen = <String, String>{};
    for (final f in Directory('$_base/data').listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      if (!RegExp(r'^ch0\d').hasMatch(name) || !name.endsWith('.json')) continue;
      final d = _json(f.path);
      if (d is! Map || d['items'] is! List) continue;
      for (final q in d['items'] as List) {
        if (q is! Map || q['stem'] == null) continue;
        final id = q['id'] as String;
        expect(seen.containsKey(id), false, reason: '题 id 重复：$id（${seen[id]} 与 $name）');
        seen[id] = name;
      }
    }
    expect(seen.isNotEmpty, true);
  });

  test('人工题表覆盖全部 206 个已覆盖的教材知识点，且题 id 真实存在', () {
    final kp = _json('tool/kp_questions.json') as Map<String, dynamic>;
    final pts = kp['points'] as Map<String, dynamic>;
    expect(pts.length, 206);
    final ids = _allQuestionIds();
    for (final e in pts.entries) {
      for (final q in e.value as List) {
        expect(ids.contains(q), true, reason: '${e.key} 引用的题不存在：$q');
      }
    }
  });

  test('复习库没有近重复题（同题多写会让「至少两道练」充数）', () {
    Set<String> grams(String s) {
      final x = s.replaceAll(RegExp(r'\s+'), '');
      return {for (var i = 0; i + 1 < x.length; i++) x.substring(i, i + 2)};
    }

    for (final f in Directory('$_base/data').listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      if (!RegExp(r'^ch0\d-review\.json$').hasMatch(name)) continue;
      final items = (_json(f.path) as Map)['items'] as List;
      // 两种口径都查：题干+选项、仅题干（0085/0087，PH-IN-60 ③）。
      final sigs = [
        [for (final q in items) grams('${q['stem']['text']}${[for (final o in (q['options'] as List? ?? [])) o['text']].join()}')],
        [for (final q in items) grams('${q['stem']['text']}')],
      ];
      for (final sig in sigs) {
      for (var i = 0; i < items.length; i++) {
        for (var j = i + 1; j < items.length; j++) {
          final inter = sig[i].intersection(sig[j]).length;
          final dice = 2 * inter / (sig[i].length + sig[j].length);
          final pair = '${items[i]['id'].toString().split('.').last}|${items[j]['id'].toString().split('.').last}';
          if (_stemTemplateOk.contains('${name.substring(0, 4)}:$pair')) continue;
          expect(dice < 0.75, true, reason: '$name ${items[i]['id']} 与 ${items[j]['id']} 近重复（$dice）');
        }
      }
      }
    }
  });
}
