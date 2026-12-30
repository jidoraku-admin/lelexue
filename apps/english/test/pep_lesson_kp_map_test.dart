import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-327：每课知识点清单覆盖与超纲校验（决定 0085）。
///
/// 清单：docs/data/english-pep-g3a-lesson-kp-map.json（知识点→页码→关键词）。
/// 规则：
/// 1. 清单结构完整（单元、板块、页码、关键词）；
/// 2. 严格口径（0085/0087）：每个词句各至少 1 处学、整点至少 2 道练（字母页、Reading time
///    按 letters.json / reading_time.json：字母全在、听首音或题目至少 2 道），否则必须登记在 [knownGaps]（待 EN-T-329～335 补齐）；
///    已补齐的缺口仍留在清单里会报错，逼着删除，清单只减不增；
/// 3. 单元词表里不在本单元教材知识点内的词，必须登记在 [knownOutOfScope]（待删除）；
///    新增超纲词会立即报错。
void main() {
  // 待补缺口（单元.板块.知识点）。补齐后从这里删除。
  // EN-T-503：这三项是教材页面上的拓展栏目（口令动作词、身体部位 chant、单双数），
  // 词超出本单元词表，按「只教本单元与已学词、不超纲」暂不进学页，登记为缺口。
  // U4 Start to read：ch023 解析去掉不存在的句子（EN-T-458）后，give us 练习只剩 ch022，待补一题。
  // 2026-12-30 教材复核后新增的点（字母音/拼读、开篇页与活动「了解点」、新补词句）产品暂无对应内容，
  // 如实登记为缺口；产品补齐后从这里删除（清单只减不增）。
  const knownGaps = <String>{
    'en.g3a.u01.a.open',
    'en.g3a.u01.a.role-play',
    'en.g3a.u01.b.activities',
    'en.g3a.u02.a.open',
    'en.g3a.u02.a.sing-play',
    'en.g3a.u02.b.activities',
    'en.g3a.u03.a.open',
    'en.g3a.u03.a.survey',
    'en.g3a.u03.b.activities',
    'en.g3a.u04.a.activities',
    'en.g3a.u04.a.open',
    'en.g3a.u04.b.activities',
    'en.g3a.u05.a.activities',
    'en.g3a.u05.a.open',
    'en.g3a.u05.b.activities',
    'en.g3a.u06.a.activities',
    'en.g3a.u06.a.open',
    'en.g3a.u06.b.activities',
  };
  // 已知超纲词（单元序号 -> 词）。EN-T-329/331 删除后从这里删除。
  const knownOutOfScope = <int, Set<String>>{};

  Map<String, dynamic> readJson(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

  bool hit(String term, String text) {
    final p = RegExp.escape(term);
    return RegExp(
      '(?<![A-Za-z])${p}s?(?![A-Za-z])',
      caseSensitive: false,
    ).hasMatch(text);
  }

  final map = readJson('../../docs/data/english-pep-g3a-lesson-kp-map.json');
  final units = (map['units'] as List).cast<Map<String, dynamic>>();

  // 合写「Point to your ear/mouth」拆成两句再匹配，与 gen_kp_map.py 的 expand_slash 一致。
  String expandSlash(String text) {
    final extra = <String>[];
    final re = RegExp(r"((?:[A-Za-z']+ )+)([A-Za-z']+)/([A-Za-z']+)");
    for (final m in re.allMatches(text)) {
      extra.add('${m[1]}${m[2]}');
      extra.add('${m[1]}${m[3]}');
    }
    return extra.isEmpty ? text : '$text ${extra.join(' ')}';
  }

  // 「学」= 学页 + cards 词卡 + explain_manifest 讲解（与 gen_kp_map.py 一致）。
  Map<String, String> learnTexts(int u) {
    final d = readJson('assets/learn/pep/unit$u.json');
    final out = <String, String>{
      for (final l in (d['lessons'] as List).cast<Map<String, dynamic>>())
        l['lessonId'] as String: jsonEncode(l),
      'cards': jsonEncode(readJson('assets/data/pep/cards/unit$u.json')),
    };
    final man = readJson('assets/data/pep/explain_manifest.json');
    for (final l in (man['lessons'] as List).cast<Map<String, dynamic>>()) {
      if ((l['lessonId'] as String).startsWith('u$u-')) {
        out['explain:${l['lessonId']}'] = jsonEncode(l);
      }
    }
    return {for (final e in out.entries) e.key: expandSlash(e.value)};
  }

  Map<String, String> bankTexts(int u) {
    final out = <String, String>{};
    final dir = Directory('assets/data/pep/question_bank');
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (!name.startsWith('unit${u}_')) continue;
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final q in (d['questions'] as List).cast<Map<String, dynamic>>()) {
        out[q['id'] as String] = jsonEncode(q);
      }
    }
    return out;
  }

  // 字母页与 Reading time 专用数据：(词句全有学, 练习题数)。
  (bool, int) extras(int u, String kind, List<String> terms) {
    if (kind == 'phonics-sound' || kind == 'phonics-read') {
      // 例词/小词在字母页上；练习在页内 practice（sounds 另加听首音题）。B 类 ≥2 次作答，A 类 ≥5（3 道+2 道备用）。
      final d = readJson('assets/learn/pep/letters.json');
      for (final pg in (d['pages'] as List).cast<Map<String, dynamic>>()) {
        if (pg['unit'] != 'Unit $u') continue;
        final on = <String>{
          for (final l in (pg['letters'] as List).cast<Map>())
            ...(l['words'] as List).cast<String>(),
          ...(pg['readWords'] as List).cast<String>(),
        };
        final want = kind == 'phonics-sound' ? 'sounds' : 'read';
        var n = (pg['practice'] as List? ?? const [])
            .where((q) => (q as Map)['kind'] == want)
            .length;
        if (want == 'sounds') n += (pg['listenFirstSound'] as List).length;
        final need = want == 'sounds' ? 2 : 5;
        return (terms.every(on.contains), n >= need ? n : 0);
      }
    } else if (kind == 'phonics') {
      final d = readJson('assets/learn/pep/letters.json');
      for (final pg in (d['pages'] as List).cast<Map<String, dynamic>>()) {
        if (pg['unit'] != 'Unit $u') continue;
        final have = {
          for (final l in (pg['letters'] as List).cast<Map>())
            '${l['upper']}${l['lower']}',
        };
        return (
          terms.every(have.contains),
          (pg['listenFirstSound'] as List? ?? const []).length,
        );
      }
    } else {
      final d = readJson('assets/learn/pep/reading_time.json');
      for (final ps in (d['passages'] as List).cast<Map<String, dynamic>>()) {
        if (ps['unit'] != 'Unit $u') continue;
        return (
          (ps['sentences'] as List).isNotEmpty,
          (ps['questions'] as List? ?? const []).length,
        );
      }
    }
    return (false, 0);
  }

  test('清单结构：六个单元，Unit 3 名称为 Our animal friends，页码与关键词齐全', () {
    expect(units.length, 6);
    expect(map['status'], startsWith('checked'));
    expect(units[2]['title'], 'Our animal friends');
    final ids = <String>{};
    for (final u in units) {
      expect(u['bigQuestion'], isNotEmpty);
      final parts = (u['parts'] as List).cast<Map<String, dynamic>>();
      expect(parts.map((p) => p['part']).toList(), ['A', 'B', 'C', 'R']);
      for (final part in parts) {
        final pts = (part['points'] as List).cast<Map<String, dynamic>>();
        expect(pts, isNotEmpty);
        for (final p in pts) {
          expect(
            ids.add(p['id'] as String),
            isTrue,
            reason: '重复 id ${p['id']}',
          );
          expect(p['pages'], matches(RegExp(r'^p\d+(-\d+)?$')));
          expect((p['terms'] as List), isNotEmpty);
        }
      }
    }
  });

  test('Letters and sounds 与 Reading time 登记为独立知识点（每单元各一）', () {
    for (final u in units) {
      final pts = (u['parts'] as List)
          .expand((p) => ((p as Map)['points'] as List).cast<Map>())
          .toList();
      expect(
        pts.where((p) => p['kind'] == 'phonics').length,
        1,
        reason: '${u['unit']} 缺 Letters and sounds',
      );
      expect(
        pts
            .where(
              (p) =>
                  p['kind'] == 'reading' &&
                  p['id'].toString().endsWith('.r.reading'),
            )
            .length,
        1,
        reason: '${u['unit']} 缺 Reading time',
      );
    }
  });

  test('每个知识点学页与练习各至少一处；缺口必须登记在 knownGaps', () {
    final actualGaps = <String>{};
    for (var i = 0; i < units.length; i++) {
      final u = i + 1;
      final learn = learnTexts(u);
      final bank = bankTexts(u);
      for (final part in (units[i]['parts'] as List).cast<Map>()) {
        for (final p in (part['points'] as List).cast<Map>()) {
          final terms = (p['terms'] as List).cast<String>();
          final kind = p['kind'] as String;
          final bool study;
          final bool prac;
          if (kind == 'phonics' ||
              kind == 'reading' ||
              kind == 'phonics-sound' ||
              kind == 'phonics-read') {
            final ex = extras(u, kind, terms);
            study = ex.$1;
            prac = ex.$2 >= 2;
          } else {
            study = terms.every((t) => learn.values.any((v) => hit(t, v)));
            final qs = <String>{
              for (final t in terms)
                for (final e in bank.entries)
                  if (hit(t, e.value)) e.key,
            };
            prac = qs.length >= 2;
          }
          final id = p['id'] as String;
          if (!(study && prac)) actualGaps.add(id);
          expect(
            p['status'],
            study && prac ? 'covered' : 'gap',
            reason: '$id 清单状态与实际不符，请重跑 apps/english/tool/gen_kp_map.py',
          );
        }
      }
    }
    expect(actualGaps.difference(knownGaps), isEmpty, reason: '出现未登记的知识点缺口');
    expect(
      knownGaps.difference(actualGaps),
      isEmpty,
      reason: '这些缺口已补齐，请从 knownGaps 删除',
    );
  });

  test('产品词不在本单元教材知识点内即报超纲（已知项待删）', () {
    for (var i = 0; i < units.length; i++) {
      final u = i + 1;
      final unit = readJson('assets/data/pep/unit$u.json');
      final all = [
        for (final part in (units[i]['parts'] as List).cast<Map>())
          for (final p in (part['points'] as List).cast<Map>())
            ...(p['terms'] as List).cast<String>(),
      ].join(' | ');
      final extra = (unit['words'] as List)
          .map((w) => (w as Map)['en'] as String)
          .where((w) => !hit(w, all))
          .toSet();
      final known = knownOutOfScope[u] ?? <String>{};
      expect(extra.difference(known), isEmpty, reason: 'Unit $u 出现超纲词');
      expect(
        known.difference(extra),
        isEmpty,
        reason: 'Unit $u 这些词已不超纲，请从 knownOutOfScope 删除',
      );
    }
  });

  test('U5 p55 terms 只保留教材原句；U6 p68 chant 每个词都有练（EN-T-378）', () {
    final pts = [
      for (final u in units)
        for (final part in (u['parts'] as List).cast<Map>())
          ...(part['points'] as List).cast<Map<String, dynamic>>(),
    ];
    Map<String, dynamic> byId(String id) =>
        pts.firstWhere((p) => p['id'] == id);
    expect(byId('en.g3a.u05.b.colours-you-like')['terms'], [
      'What colours do you like',
      'I like red and pink',
    ]);
    final chant = byId('en.g3a.u06.b.chant-body');
    final practice = chant['practice'] as Map;
    for (final t in ['legs', 'bee', 'wings', 'eyes', 'toes']) {
      expect(chant['terms'], contains(t));
      expect((practice[t] as List), isNotEmpty, reason: 'chant 词 $t 无练');
    }
  });

  test('Revision 与附录 1–6 已登记页码（EN-T-327）', () {
    final back = (map['backMatter'] as List).cast<Map<String, dynamic>>();
    expect(back.length, 7);
    expect(back.first['pages'], 'p74-77');
    expect(back.last['pages'], 'p91');
    for (final b in back) {
      expect(b['pages'], matches(RegExp(r'^p\d+(-\d+)?$')));
    }
  });

  test('课本三个活动（听做、数身体部位、单双数）标为「活动，不要求掌握」并有对应小游戏（EN-T-511）', () {
    const expected = {
      'en.g3a.u03.a.listen-do': 'listen_do',
      'en.g3a.u06.b.chant-body': 'count_parts',
      'en.g3a.u06.b.odd-even': 'odd_even',
    };
    final activities = readJson('assets/data/pep/textbook_activities.json');
    final byUnit = activities['units'] as Map<String, dynamic>;
    final games = {
      for (final u in byUnit.values) ...(u as Map<String, dynamic>).keys,
    };
    final found = <String, String>{};
    void walk(Object? o) {
      if (o is Map<String, dynamic>) {
        final id = o['id'];
        if (id is String && expected.containsKey(id)) {
          expect(o['requirement'], 'activity', reason: id);
          found[id] = o['activityGame'] as String;
        }
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    walk(map);
    expect(found, expected);
    for (final g in found.values) {
      expect(games, contains(g), reason: '小游戏 $g 要有数据');
    }
  });
}
