import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/content_release.dart';

List<ContentEntry> draft(String unitTitle) => [
  const ContentEntry(EntryKind.stage, {'id': 's3', 'name': '三年级'}),
  const ContentEntry(EntryKind.book, {
    'id': 'b1',
    'stageId': 's3',
    'name': '上册',
  }),
  ContentEntry(EntryKind.unit, {
    'id': 'u01',
    'bookId': 'b1',
    'title': unitTitle,
  }),
];

final t0 = DateTime(2026, 12, 4);

void main() {
  test('校验不通过不发布', () {
    final s = ContentReleaseStore();
    final r = s.publish([
      const ContentEntry(EntryKind.unit, {'id': 'u01'}),
    ], t0);
    expect(r.ok, isFalse);
    expect(s.history, isEmpty);
    expect(s.current, isNull);
  });

  test('预览不产生版本', () {
    final s = ContentReleaseStore();
    expect(s.preview(draft('Hello')), isEmpty);
    expect(s.history, isEmpty);
  });

  test('发布递增版本并设为当前', () {
    final s = ContentReleaseStore();
    s.publish(draft('A'), t0);
    final r = s.publish(draft('B'), t0, note: '修正');
    expect(r.release!.version, 2);
    expect(s.current!.version, 2);
  });

  test('回滚只改当前版本，历史保留；越界返回 false', () {
    final s = ContentReleaseStore();
    s.publish(draft('A'), t0);
    s.publish(draft('B'), t0);
    expect(s.rollback(1), isTrue);
    expect(s.current!.version, 1);
    expect(s.history.length, 2);
    expect(s.rollback(3), isFalse);
    expect(s.rollback(0), isFalse);
  });

  test('只影响新学：已固定学生不随发布与回滚变化', () {
    final s = ContentReleaseStore();
    expect(s.pinFor('old'), isNull);
    s.publish(draft('A'), t0);
    expect(s.pinFor('old')!.version, 1);
    s.publish(draft('B'), t0);
    expect(s.pinFor('old')!.version, 1);
    expect(s.pinFor('new')!.version, 2);
    s.rollback(1);
    expect(s.pinFor('new')!.version, 2);
    expect(s.pinFor('newer')!.version, 1);
  });
}
