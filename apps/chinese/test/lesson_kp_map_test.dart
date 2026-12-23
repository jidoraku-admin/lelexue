import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

// CH-92（0085）：docs/data/chinese-g3a-lesson-kp-map.json 与教材三表、产品字卡逐字比对。
// 产品数据变动后须重跑 tool/gen_lesson_kp_map.py，否则本测试失败（防止映射表过期）。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final map = _json('../../docs/data/chinese-g3a-lesson-kp-map.json');
  final lessons = (map['lessons'] as Map<String, dynamic>)
      .cast<String, Map<String, dynamic>>();

  test('写字表共 250 字，识字表去掉蓝色多音字后覆盖 8 个单元', () {
    var write = 0;
    final shizi = <String>{};
    for (final l in lessons.values) {
      final tb = l['textbook'] as Map<String, dynamic>;
      write += (tb['xieziBiao'] as String).runes.length;
      shizi.addAll((tb['shiziBiao'] as String).split(''));
    }
    expect(write, 250);
    expect(shizi.length, greaterThanOrEqualTo(240));
    expect((map['units'] as Map).length, 8);
  });

  test('每课字卡、听写字与产品学页数据一致', () {
    for (var u = 1; u <= 8; u++) {
      final d = _json('$testVolumeDir/chinese-learn-unit$u.json');
      for (final l in (d['lessons'] as List).cast<Map<String, dynamic>>()) {
        final e = lessons['${l['lesson']}']!;
        final p = e['product'] as Map<String, dynamic>;
        expect(p['learnLessonId'], l['lessonId']);
        expect(p['charCards'], (l['charCards'] as Map).keys.join());
        expect(
          p['dictationWriteChars'],
          ((l['writeChars'] as List?) ?? []).join(),
        );
      }
    }
  });

  test('缺口记录与教材表、产品字卡逐字重算一致', () {
    for (final entry in lessons.entries) {
      final tb = entry.value['textbook'] as Map<String, dynamic>;
      final p = entry.value['product'] as Map<String, dynamic>;
      final g = entry.value['gaps'] as Map<String, dynamic>;
      final rec = tb['shiziBiao'] as String;
      final wri = tb['xieziBiao'] as String;
      final cards = p['charCards'] as String;
      final dict = p['dictationWriteChars'] as String;
      expect(
        g['shiziMissingCard'],
        rec.split('').where((c) => !cards.contains(c)).join(),
        reason: entry.key,
      );
      expect(
        g['dictationMissing'],
        wri.split('').where((c) => !dict.contains(c)).join(),
        reason: entry.key,
      );
      if (int.tryParse(entry.key) != null) {
        // 识字加油站字卡挂在写字表归属课（第 8、12、22 课），后接园地的识字表字也算本课教材字（CH-95）。
        final garden = {'8': 'g3', '12': 'g4', '22': 'g7'}[entry.key];
        final gardenChars = garden == null
            ? ''
            : (lessons[garden]!['textbook'] as Map)['shiziBiao'] as String;
        expect(
          g['cardNotInTextbook'],
          cards
              .split('')
              .where((c) => !(rec + wri + gardenChars).contains(c))
              .join(),
          reason: entry.key,
        );
      }
    }
  });

  test('单元级条目：8 个单元都有语文要素，引用的学页与阅读题 id 真实存在', () {
    final ui = map['unitItems'] as Map<String, dynamic>;
    expect(ui.length, 8);
    final afterClassIds = <String>{
      for (final l
          in (_json(
                '$testVolumeDir/chinese-g3a-after-class-items.json',
              )['lessons']
              as List))
        for (final i in ((l as Map)['items'] as List))
          (i as Map)['id'] as String,
    };
    for (var u = 1; u <= 8; u++) {
      final items = (ui['$u'] as List).cast<Map<String, dynamic>>();
      expect(items.first['kind'], '语文要素');
      final unit = _json('$testVolumeDir/chinese-unit$u.json');
      final qs = (unit['stepD_reading'] as Map)['questions'] as List;
      final rq = qs
          .map((q) => 'unit$u.stepD_reading.${(q as Map)['id']}')
          .toSet();
      final learn = _json('$testVolumeDir/chinese-learn-unit$u.json');
      final lids = (learn['lessons'] as List)
          .map((l) => (l as Map)['lessonId'])
          .toSet();
      for (final it in items) {
        expect(['covered', 'partial', 'missing'], contains(it['status']));
        for (final id in (it['productIds'] as List).cast<String>()) {
          if (id.endsWith('#skill')) {
            expect(lids, contains(id.split('#').first), reason: id);
          } else if (id.startsWith('garden.u')) {
            expect(id, 'garden.u$u');
            expect(
              File('$testVolumeDir/chinese-garden-unit$u.json').existsSync(),
              isTrue,
              reason: id,
            );
          } else if (RegExp(r'^a\d+-\d+$').hasMatch(id)) {
            expect(afterClassIds, contains(id), reason: id);
          } else {
            expect(rq, contains(id), reason: id);
          }
        }
      }
    }
  });

  test('课后题要点：每课逐条列出，引用的学页屏真实存在，状态不虚报', () {
    final screens = <String, Set<String>>{};
    for (var u = 1; u <= 8; u++) {
      final learn = _json('$testVolumeDir/chinese-learn-unit$u.json');
      for (final l in (learn['lessons'] as List).cast<Map<String, dynamic>>()) {
        screens[l['lessonId'] as String] = {
          for (final s in (l['screens'] as List)) (s as Map)['type'] as String,
        };
      }
    }
    final afterCards = {
      for (final l
          in (_json(
                    '../../docs/data/chinese-g3a-after-class-items.json',
                  )['lessons']
                  as List)
              .cast<Map<String, dynamic>>())
        l['lesson'] as int: l['cards'] as List,
    };
    var total = 0;
    for (final e in lessons.entries) {
      final items = (e.value['afterClassItems'] as List)
          .cast<Map<String, dynamic>>();
      final tb = e.value['textbook'] as Map<String, dynamic>;
      if ((tb['afterClass'] as String).isNotEmpty) {
        expect(items, isNotEmpty, reason: e.key);
      }
      for (final it in items) {
        total++;
        expect(['covered', 'partial', 'missing'], contains(it['status']));
        final ids = (it['productIds'] as List).cast<String>();
        expect(
          ids.isEmpty,
          it['status'] == 'missing',
          reason: '${e.key} ${it['textbook']}',
        );
        for (final id in ids) {
          final parts = id.split('#');
          if (parts[0].startsWith('after-class-l')) {
            // CH-113：课后题要点卡 after-class-l<课>#card<序号>，对应 CH-100 数据里该课第 N 张卡
            final n = int.parse(parts[0].substring('after-class-l'.length));
            final k = int.parse(parts[1].substring('card'.length));
            expect(afterCards[n]!.length, greaterThanOrEqualTo(k), reason: id);
            continue;
          }
          expect(screens[parts[0]], contains(parts[1]), reason: id);
        }
      }
    }
    expect(total, greaterThan(60));
  });

  test('CH-93-a 错字已更正：缺口里不再有产品多出的错字', () {
    String card(String k) =>
        (lessons[k]!['gaps'] as Map)['cardNotInTextbook'] as String;
    for (final k in ['8', '10', '12', '18', '22', '26']) {
      expect(card(k), '', reason: '第$k课');
    }
  });
}
