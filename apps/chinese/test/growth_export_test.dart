import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/knowledge_map.dart';
import 'package:lelexue_chinese/domain/review_book.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/growth_export.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

/// CH-80：成长一页接入导出（名称表、已上线总数、待复习数）。
void main() {
  const dir = 'assets/tongbian/g3a';
  Map<String, dynamic> j(String f) =>
      jsonDecode(File('$dir/$f').readAsStringSync()) as Map<String, dynamic>;
  final map = ChineseKnowledgeMap.fromJson(j('chinese-knowledge-points.json'));
  final toc = TextbookToc.fromJson(j('toc.json'));
  final today = DateTime(2026, 12, 21);

  Future<ChineseGrowthExport> build(InMemoryProgressStorage s) =>
      loadChineseGrowthExport(
        storage: s,
        today: () => today,
        mapLoader: () async => map,
        tocLoader: () async => toc,
      );

  test('名称来自内容包：课题、单元固定叫法；查不到的不导出', () async {
    final e = await build(InMemoryProgressStorage());
    expect(e.knowledgePointNames['chinese.g3.v1.u01.k101'], '大青树下的小学（识字）');
    expect(e.knowledgePointNames['chinese.g3.v1.u02.k150'], '第 2 单元 词语接龙');
    expect(e.knowledgePointNames['chinese.g3.v1.u02.k200'], '第 2 单元 词句与阅读运用');
    expect(e.knowledgePointNames.length, e.publishedCount);
  });

  test('已上线总数取内容包清单；兜底编号不计入', () async {
    final e = await build(InMemoryProgressStorage());
    expect(e.publishedCount, map.allKnowledgePoints.length);
    expect(e.publishedCount, greaterThan(0));
    final withFallback = ChineseKnowledgeMap.fromJson({
      'units': {
        '1': {
          'match': {
            'a': 'chinese.g3.v1.u01.k101',
            'b': 'chinese.g3.v1.u01.k900',
          },
        },
      },
    });
    final e2 = await loadChineseGrowthExport(
      storage: InMemoryProgressStorage(),
      mapLoader: () async => withFallback,
      tocLoader: () async => toc,
    );
    expect(e2.publishedCount, 1);
    expect(e2.knowledgePointNames.keys, ['chinese.g3.v1.u01.k101']);
  });

  test('无调度记录时待复习数为 0；空用户 ID 也返回 0', () async {
    final e = await build(InMemoryProgressStorage());
    expect(await e.dueCount('stu-1'), 0);
    expect(await e.dueCount(''), 0);
  });

  test('待复习数只读本科调度记录：到期计入、未到期不计、按用户隔离', () async {
    final s = InMemoryProgressStorage();
    final book = ChineseReviewBook()
      ..registerMastered('chinese.g3.v1.u01.k101', DateTime(2026, 12, 14))
      ..registerMastered('chinese.g3.v1.u01.k102', DateTime(2026, 12, 21));
    await ChineseReviewBookRepository(s, userId: UserId('stu-1')).save(book);
    final e = await build(s);
    expect(await e.dueCount('stu-1'), 1);
    expect(await e.dueCount('stu-2'), 0);
  });
}
