import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/content_validation.dart';

const kp = 'english.g3.v1.u01.k001';

List<ContentEntry> good() => [
  const ContentEntry(EntryKind.stage, {'id': 's3', 'name': '三年级'}),
  const ContentEntry(EntryKind.book, {
    'id': 'b1',
    'stageId': 's3',
    'name': '上册',
  }),
  const ContentEntry(EntryKind.unit, {
    'id': 'u01',
    'bookId': 'b1',
    'title': 'Hello',
  }),
  const ContentEntry(EntryKind.knowledgePoint, {
    'id': kp,
    'unitId': 'u01',
    'name': '问候',
    'pattern': 'Hello, I am ...',
  }),
  const ContentEntry(EntryKind.word, {
    'en': 'cat',
    'zh': '猫',
    'unitId': 'u01',
    'page': '4',
  }),
  const ContentEntry(EntryKind.sentence, {
    'pattern': 'Hello',
    'zh': '你好',
    'unitId': 'u01',
    'knowledgePointId': kp,
  }),
];

void main() {
  test('完整一批通过', () {
    expect(validateContent(good()), isEmpty);
  });

  test('编号重复', () {
    final r = validateContent([...good(), good()[1]]);
    expect(r.where((i) => i.message == '编号重复').length, 1);
  });

  test('引用不存在', () {
    final r = validateContent([
      ...good(),
      const ContentEntry(EntryKind.word, {
        'en': 'dog',
        'zh': '狗',
        'unitId': 'u99',
        'page': '5',
      }),
    ]);
    expect(r.single.field, 'unitId');
  });

  test('知识点未被映射', () {
    final r = validateContent([
      ...good(),
      const ContentEntry(EntryKind.knowledgePoint, {
        'id': 'english.g3.v1.u01.k002',
        'unitId': 'u01',
        'name': '颜色',
        'pattern': 'What colour ...',
      }),
    ]);
    expect(r.single.message, contains('未被任何'));
  });

  test('字段缺失在整体校验中报告', () {
    final r = validateContent([
      ...good(),
      const ContentEntry(EntryKind.stage, {'id': 's4'}),
    ]);
    expect(r.any((i) => i.field == 'name'), isTrue);
  });
}
