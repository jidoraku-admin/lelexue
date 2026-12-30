import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, ByteData;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';

/// 旧进度验证（C-IN-316 之后）：v25 的旧进度里，课上的星和「练」「闯」灯来自旧粗编码；
/// 细分后新编码要继承课级状态，学过、练过的状态只升不降。
void main() {
  final raw = File('assets/rj/g9a/data/kp-legacy-split.json').readAsStringSync();
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final lessons = data['lessons'] as Map<String, dynamic>;

  setUp(() {
    ChemistryScoring.legacySplit = {
      for (final e in (data['split'] as Map<String, dynamic>).entries)
        e.key: [for (final c in e.value as List) c as String],
    };
    ChemistryScoring.legacyLessons = {
      for (final e in lessons.entries)
        e.key: (
          [for (final c in (e.value as Map)['old'] as List) c as String],
          [for (final c in (e.value as Map)['new'] as List) c as String],
        ),
    };
  });
  tearDown(() {
    ChemistryScoring.legacySplit = const {};
    ChemistryScoring.legacyLessons = const {};
  });

  Map<String, Object?> oldProgress(List<String> olds, int level) => {
    'version': 1,
    'tallies': [
      for (final k in olds)
        {'kp': k, 'level': level, 'attempts': 5, 'correct': 5},
    ],
    'mastered': [
      for (final k in olds) {'kp': k, 'level': level},
    ],
    'twoStarAt': <String, String>{},
    'reviewPassed': <String>[],
    'level2QuestionIds': <String, List<String>>{},
  };

  test('loadLegacyKpSplit 读到每课的新旧编码', () async {
    await loadLegacyKpSplit(_FileBundle());
    expect(ChemistryScoring.legacyLessons.length, lessons.length);
    expect(ChemistryScoring.legacyLessons.length, greaterThan(15));
  });

  test('旧版整课某星级已掌握：新编码同星级都算掌握（每课、每个星级）', () {
    for (final e in lessons.entries) {
      final olds = [for (final c in (e.value as Map)['old'] as List) c as String];
      final news = [for (final c in (e.value as Map)['new'] as List) c as String];
      for (var level = 1; level <= 3; level++) {
        final s = ChemistryScoring(userId: UserId('legacy'))
          ..restore(oldProgress(olds, level));
        for (final o in olds) {
          expect(s.isMastered(o, level), isTrue, reason: '${e.key} 旧 $o');
        }
        for (final n in news) {
          expect(s.isMastered(n, level), isTrue, reason: '${e.key} $n $level★');
        }
      }
    }
  });

  test('旧版没有学全的课不凭空多星：旧点缺一个，新点不继承课级', () {
    final e = lessons.entries.firstWhere(
      (e) => ((e.value as Map)['old'] as List).length > 1,
    );
    final olds = [for (final c in (e.value as Map)['old'] as List) c as String];
    final news = [for (final c in (e.value as Map)['new'] as List) c as String];
    final s = ChemistryScoring(userId: UserId('legacy'))
      ..restore(oldProgress(olds.skip(1).toList(), 1));
    final onlyNew = news.where((n) => !olds.contains(n) && !ChemistryScoring.legacySplit.entries.any((s) => s.value.contains(n) && olds.skip(1).contains(s.key)));
    for (final n in onlyNew) {
      expect(s.isMastered(n, 1), isFalse, reason: '${e.key} $n');
    }
  });

  test('课星级和「练」灯：旧进度载入后每课星数不少于旧版', () {
    for (final lesson in chemistryLessons) {
      final l = lessons[lesson.id] as Map?;
      if (l == null) continue;
      final olds = [for (final c in l['old'] as List) c as String];
      for (var level = 1; level <= 3; level++) {
        // 旧版：本课旧点该星级全掌握，课星数 ≥ level（题目按本课点各出一题）。
        final s = ChemistryScoring(userId: UserId('legacy'))
          ..restore(oldProgress(olds, level));
        final qs = [
          for (final p in lesson.points)
            for (var lv = 1; lv <= level; lv++)
              Question(
                id: 'q-$p-$lv',
                knowledgePointId: chemistryCatalog.fullId(p),
                level: lv,
                prompt: 'p',
                options: const ['a', 'b', 'c'],
                answerIndex: 0,
                explanation: 'e',
              ),
        ];
        // 只有 level 星的旧进度：低星级也要算过（旧版整课到 level★ 时 1..level★ 都已达标）。
        final all = ChemistryScoring(userId: UserId('legacy'));
        final json = oldProgress(olds, 1);
        for (var lv = 2; lv <= level; lv++) {
          (json['tallies']! as List).addAll(
            (oldProgress(olds, lv)['tallies']! as List),
          );
          (json['mastered']! as List).addAll(
            (oldProgress(olds, lv)['mastered']! as List),
          );
        }
        all.restore(json);
        expect(
          lessonStars(lesson, qs, all),
          greaterThanOrEqualTo(level),
          reason: '${lesson.id} 旧版 $level★',
        );
        expect(s.isMastered(olds.first, level), isTrue);
      }
    }
  });
}

class _FileBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) async =>
      parser(await loadString(key));
}
