import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/batch_import.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/content_validation.dart';

/// WBS 22.1（EN-T-104）：Unit 2 数据包经 1.3 导入、1.4 整体校验通过。
void main() {
  const dir = '../../docs/data/english-g3a-u2-entry';
  const files = {
    EntryKind.stage: 'stage.tsv',
    EntryKind.book: 'book.tsv',
    EntryKind.unit: 'unit.tsv',
    EntryKind.knowledgePoint: 'knowledge_point.tsv',
    EntryKind.word: 'word.tsv',
    EntryKind.sentence: 'sentence.tsv',
  };

  test('Unit 2 数据包导入无错误且整体校验通过', () {
    final all = <ContentEntry>[];
    final counts = <EntryKind, int>{};
    files.forEach((kind, f) {
      final r = importTable(kind, File('$dir/$f').readAsStringSync());
      expect(r.errors, isEmpty, reason: f);
      counts[kind] = r.entries.length;
      all.addAll(r.entries);
    });
    expect(validateContent(all), isEmpty);
    expect(counts[EntryKind.knowledgePoint], 7);
    expect(counts[EntryKind.sentence], 7);
    expect(counts[EntryKind.word], 26);
  });

  test('Unit 2 TSV 与 unit2.json 的单词、知识点逐项一致', () {
    final j = jsonDecode(
      File('assets/data/unit2.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    List<List<String>> rows(String f) =>
        File('$dir/$f')
            .readAsLinesSync()
            .skip(1)
            .where((l) => l.isNotEmpty)
            .map((l) => l.split('\t'))
            .toList();
    final words = [
      for (final w in j['words'] as List) '${w['en']}|${w['zh']}|${w['page']}',
    ];
    expect([
      for (final r in rows('word.tsv')) '${r[0]}|${r[1]}|${r[3]}',
    ], words);
    final kps = [
      for (final k in j['knowledgePoints'] as List)
        '${k['id']}|${k['name']}|${k['pattern']}',
    ];
    expect([
      for (final r in rows('knowledge_point.tsv')) '${r[0]}|${r[2]}|${r[3]}',
    ], kps);
  });
}
