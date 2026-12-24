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

  test('缺口记录与教材表、全册产品字卡逐字重算一致', () {
    // CH-122：字卡、听写字放在别的课（如「吞」在第 14 课、园地八的字在第 25 课）不算缺
    var allCards = '';
    var allWrite = '';
    var allTb = '';
    for (final e in lessons.values) {
      final p = e['product'] as Map<String, dynamic>;
      final tb = e['textbook'] as Map<String, dynamic>;
      allCards += p['charCards'] as String;
      allWrite += p['dictationWriteChars'] as String;
      allTb += (tb['shiziBiao'] as String) + (tb['xieziBiao'] as String);
    }
    for (final entry in lessons.entries) {
      final tb = entry.value['textbook'] as Map<String, dynamic>;
      final p = entry.value['product'] as Map<String, dynamic>;
      final g = entry.value['gaps'] as Map<String, dynamic>;
      final rec = tb['shiziBiao'] as String;
      final wri = tb['xieziBiao'] as String;
      expect(
        g['shiziMissingCard'],
        rec.split('').where((c) => !allCards.contains(c)).join(),
        reason: entry.key,
      );
      expect(
        g['dictationMissing'],
        wri.split('').where((c) => !allWrite.contains(c)).join(),
        reason: entry.key,
      );
      if (int.tryParse(entry.key) != null) {
        expect(
          g['cardNotInTextbook'],
          (p['charCards'] as String)
              .split('')
              .where((c) => !allTb.contains(c))
              .join(),
          reason: entry.key,
        );
      } else {
        expect(g['cardNotInTextbook'], '', reason: entry.key);
      }
      // 陈旧记录已清：全册没有任何缺卡、缺听写
      expect(g['shiziMissingCard'], '', reason: entry.key);
      expect(g['dictationMissing'], '', reason: entry.key);
      expect(g['cardNotInTextbook'], '', reason: entry.key);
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
      final gardenGroups = {
        for (final g
            in (_json('$testVolumeDir/chinese-garden-unit$u.json')['groups']
                as List))
          (g as Map)['id'] as String,
      };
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
          } else if (gardenGroups.contains(id)) {
            // CH-122：习作、口语交际、园地各栏、读书吧引用 chinese-garden-unit<N>.json 的题组 id
          } else if (RegExp(r'^after-class-l\d+#card\d+$').hasMatch(id)) {
            // CH-128：园地六小练笔挂 CH-100 要点卡（卡的存在性由课后题测试逐条核对）
          } else if (RegExp(r'^a\d+-\d+$').hasMatch(id)) {
            expect(afterClassIds, contains(id), reason: id);
          } else {
            expect(rq, contains(id), reason: id);
          }
        }
      }
    }
  });

  test('CH-122 防回退：产品里有题组而状态写 missing 时失败', () {
    final ui = map['unitItems'] as Map<String, dynamic>;
    for (var u = 1; u <= 8; u++) {
      final groups = [
        for (final g
            in (_json('$testVolumeDir/chinese-garden-unit$u.json')['groups']
                as List))
          (g as Map)['id'] as String,
      ];
      final items = (ui['$u'] as List).cast<Map<String, dynamic>>();
      for (final it in items) {
        final ids = (it['productIds'] as List).cast<String>();
        expect(
          ids.isEmpty,
          it['status'] == 'missing',
          reason: '第$u单元 ${it['kind']}',
        );
      }
      void need(String kind, bool Function(String) pick) {
        if (!groups.any(pick)) return;
        final it = items.firstWhere(
          (i) => i['kind'] == kind,
          orElse: () => <String, dynamic>{},
        );
        expect(it.isNotEmpty, isTrue, reason: '第$u单元缺「$kind」条目');
        expect(it['status'], isNot('missing'), reason: '第$u单元 $kind');
        expect(
          (it['productIds'] as List).cast<String>().where(groups.contains),
          isNotEmpty,
          reason: '第$u单元 $kind',
        );
      }

      need('口语交际', (g) => g == 'speak$u');
      need('习作', (g) => g == 'composition$u');
      need('语文园地等', (g) => g.startsWith('garden$u-'));
    }
    List<Map<String, dynamic>> kind(String k) => [
      for (final l in ui.values)
        for (final i in (l as List))
          if ((i as Map)['kind'] == k) i.cast<String, dynamic>(),
    ];
    expect(kind('古诗').length, 2);
    expect(kind('古诗').expand((i) => (i['productIds'] as List)).length, 12);
    expect(kind('快乐读书吧').length, 1);
    expect(kind('习作').length, 8);
    expect(kind('口语交际').length, 4);
    expect(kind('语文园地等').length, 8);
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
          if (parts.length == 1 && id.startsWith('unit')) {
            // CH-122：预测、观察类要点挂本单元原创阅读题 unit<N>.stepD_reading.r<序号>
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
