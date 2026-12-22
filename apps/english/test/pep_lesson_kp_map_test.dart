import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-327：每课知识点清单覆盖与超纲校验（决定 0085）。
///
/// 清单：docs/data/english-pep-g3a-lesson-kp-map.json（知识点→页码→关键词）。
/// 规则：
/// 1. 清单结构完整（单元、板块、页码、关键词）；
/// 2. 每个知识点要有学页与练习各一处，否则必须登记在 [knownGaps]（待 EN-T-329～335 补齐）；
///    已补齐的缺口仍留在清单里会报错，逼着删除，清单只减不增；
/// 3. 单元词表里不在本单元教材知识点内的词，必须登记在 [knownOutOfScope]（待删除）；
///    新增超纲词会立即报错。
void main() {
  // 待补缺口（单元.板块.知识点）。补齐后从这里删除。
  const knownGaps = <String>{
    'en.g3a.u01.a.body-words',
    'en.g3a.u01.a.letters-a-d',
    'en.g3a.u01.b.share-thanks',
    'en.g3a.u01.b.start-to-read',
    'en.g3a.u01.c.project-self',
    'en.g3a.u01.r.reading',
    'en.g3a.u02.a.greet-chant',
    'en.g3a.u02.a.letters-e-h',
    'en.g3a.u02.b.i-have',
    'en.g3a.u02.r.reading',
    'en.g3a.u03.a.listen-do',
    'en.g3a.u03.a.letters-i-l',
    'en.g3a.u03.b.start-to-read',
    'en.g3a.u03.c.project-self',
    'en.g3a.u03.r.reading',
    'en.g3a.u04.a.do-you-like',
    'en.g3a.u04.a.fruit-words',
    'en.g3a.u04.a.letters-m-p',
    'en.g3a.u04.b.we-can-help',
    'en.g3a.u04.b.plants-need',
    'en.g3a.u04.b.start-to-read',
    'en.g3a.u04.c.project-self',
    'en.g3a.u04.r.reading',
    'en.g3a.u05.a.mix-colours',
    'en.g3a.u05.a.letters-q-u',
    'en.g3a.u05.b.start-to-read',
    'en.g3a.u05.c.project-self',
    'en.g3a.u05.r.reading',
    'en.g3a.u06.a.how-old',
    'en.g3a.u06.a.letters-v-z',
    'en.g3a.u06.b.yuan',
    'en.g3a.u06.b.start-to-read',
    'en.g3a.u06.c.project-self',
    'en.g3a.u06.r.reading',
  };
  // 已知超纲词（单元序号 -> 词）。EN-T-329/331 删除后从这里删除。
  const knownOutOfScope = <int, Set<String>>{
    1: {'goodbye'},
    2: {'friend'},
    4: {'seed', 'leaf', 'tall', 'short', 'green', 'red', 'yellow'},
    5: {'look'},
  };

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

  Map<String, String> learnTexts(int u) {
    final d = readJson('assets/learn/pep/unit$u.json');
    return {
      for (final l in (d['lessons'] as List).cast<Map<String, dynamic>>())
        l['lessonId'] as String: jsonEncode(l),
    };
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
          final study = terms.any((t) => learn.values.any((v) => hit(t, v)));
          final prac = terms.any((t) => bank.values.any((v) => hit(t, v)));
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
}
