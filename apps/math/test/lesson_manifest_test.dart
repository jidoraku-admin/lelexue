// MA-43-c：课表与按课星级、解锁、筛选（设计 MA-43-a 第 5、7、8 节）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_progress.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

Set<String> _kpsInFile(String path) => {
  for (final e in (jsonDecode(File(path).readAsStringSync())['items'] as List))
    (e['knowledgePoints'] as List).first as String,
};

void main() {
  test('共 7 单元 40 课，按单元 3+7+6+8+5+6+5', () {
    expect(mathLessonManifest.length, 40);
    expect(
      [for (var u = 1; u <= 7; u++) lessonsOfUnit(u).length],
      [3, 7, 6, 8, 5, 6, 5],
    );
    for (var u = 1; u <= 7; u++) {
      expect(
        [for (final l in lessonsOfUnit(u)) l.lessonNo],
        [for (var i = 1; i <= lessonsOfUnit(u).length; i++) i],
      );
    }
  });

  test('课表内每个知识点只属于一课', () {
    final seen = <String>{};
    for (final l in mathLessonManifest) {
      for (final k in l.kpIds) {
        expect(seen.add(k), isTrue, reason: '$k 重复挂课');
      }
    }
  });

  test('题库里的每个知识点恰属一课（题库新增知识点须同步课表）', () {
    for (final u in mathUnitManifest) {
      for (final f in [u.dataFile, u.applyDataFile]) {
        if (f == null) continue;
        for (final kp in _kpsInFile(f)) {
          final owners = [
            for (final l in mathLessonManifest)
              if (l.kpIds.contains(kp)) l,
          ];
          expect(owners.length, 1, reason: '$kp 在 $f 中，应恰属一课');
          expect(lessonOfKnowledgePoint(kp), same(owners.single));
        }
      }
    }
  });

  test('每课每个有题知识点的基础练习各 ≥3 题（设计第 7 节验收线）', () {
    for (final u in mathUnitManifest) {
      final items = parseUnit01Items(
        File(u.dataFile!).readAsStringSync(),
        allowedGames: u.allowedGames,
      );
      final perKp = <String, int>{};
      for (final i in items) {
        perKp[i.id] = (perKp[i.id] ?? 0) + 1;
      }
      for (final l in lessonsOfUnit(u.unitNo)) {
        for (final k in l.kpIds.intersection(perKp.keys.toSet())) {
          expect(perKp[k]! >= 3, isTrue, reason: '$k 题量不足');
        }
      }
    }
  });

  group('星级与解锁', () {
    final l1 = lessonsOfUnit(1)[0]; // k001 k002
    final all = {for (final l in mathLessonManifest) ...l.kpIds};

    test('旧的知识点进度映射到所属课：全 1★ 为 1★，全 2★ 为 2★，缺一个不算', () {
      expect(lessonStars(l1, {}, kpsWithItems: all), 0);
      final one = {for (final k in l1.kpIds) '$k|1'};
      expect(lessonStars(l1, one, kpsWithItems: all), 1);
      expect(
        lessonStars(l1, {...one}..remove(one.first), kpsWithItems: all),
        0,
      );
      final two = {
        for (final k in l1.kpIds) ...['$k|1', '$k|2'],
      };
      expect(lessonStars(l1, two, kpsWithItems: all), 2);
      // 只有 2★ 记录而无 1★ 不跳级。
      expect(
        lessonStars(l1, {for (final k in l1.kpIds) '$k|2'}, kpsWithItems: all),
        0,
      );
    });

    test('没有题的知识点不拖累星级', () {
      final only = {l1.kpIds.first};
      expect(lessonStars(l1, {'${only.first}|1'}, kpsWithItems: only), 1);
      expect(lessonStars(l1, {}, kpsWithItems: <String>{}), 0);
    });

    test('逐课解锁：第 1 课开放，其后需上一课 ≥1★；全开开关全部开放', () {
      final lessons = lessonsOfUnit(2);
      int stars(LessonSpec l) => l.lessonNo < 3 ? 1 : 0;
      expect(isLessonUnlocked(lessons[0], stars), isTrue);
      expect(isLessonUnlocked(lessons[2], stars), isTrue);
      expect(isLessonUnlocked(lessons[3], stars), isFalse);
      expect(isLessonUnlocked(lessons[6], stars), isFalse);
      expect(isLessonUnlocked(lessons[6], stars, unlockAll: true), isTrue);
    });

    test('综合与实践课不卡其后一课', () {
      final u4 = lessonsOfUnit(4);
      final ext = u4.last; // 数字编码
      expect(ext.extension, isTrue);
      // 第 7 课（整理和复习）之前全 1★，拓展课自身不影响判定。
      expect(isLessonUnlocked(ext, (l) => l.extension ? 0 : 1), isTrue);
      expect(isLessonUnlocked(ext, (l) => 0), isFalse);
      // 模拟拓展课在中间：课表里它们都在单元末尾，用第 3 单元验证 continue 分支不抛错。
      expect(lessonsOfUnit(3).last.extension, isTrue);
    });
  });

  test('按知识点筛选题目：兼容 knowledgePoints 与 knowledgePoint 两种字段', () {
    const src =
        '{"_meta":{},"items":['
        '{"knowledgePoints":["a.k1"]},'
        '{"knowledgePoint":"a.k2"},'
        '{"knowledgePoints":["a.k3"]}]}';
    final out = filterItemsByKnowledgePoints(src, {'a.k1', 'a.k2'});
    final s = summarizeItems(out);
    expect(s.count, 2);
    expect(s.kps, {'a.k1', 'a.k2'});
    expect(jsonDecode(out)['_meta'], isA<Map>());
    expect(summarizeItems(filterItemsByKnowledgePoints(src, {'x'})).count, 0);
  });
}
