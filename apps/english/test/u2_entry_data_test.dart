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
}
