import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';

void main() {
  test('合法知识点通过', () {
    const e = ContentEntry(EntryKind.knowledgePoint, {
      'id': 'english.g3.v1.u01.k001',
      'unitId': 'u01',
      'name': '问候',
      'pattern': 'Hello, I am ...',
    });
    expect(validateEntry(e), isEmpty);
  });

  test('缺必填字段逐项报错', () {
    final errs = validateEntry(
      const ContentEntry(EntryKind.word, {'en': 'cat'}),
    );
    expect(errs.map((x) => x.field), containsAll(['zh', 'unitId', 'page']));
  });

  test('知识点编码格式错误', () {
    const e = ContentEntry(EntryKind.knowledgePoint, {
      'id': 'english.g3.v1.u1.k1',
      'unitId': 'u01',
      'name': 'x',
      'pattern': 'y',
    });
    expect(validateEntry(e).single.field, 'id');
  });

  test('页码与英文校验', () {
    const e = ContentEntry(EntryKind.word, {
      'en': '123',
      'zh': '数',
      'unitId': 'u01',
      'page': '0',
    });
    expect(validateEntry(e).map((x) => x.field), containsAll(['page', 'en']));
  });

  test('句型引用的知识点编码须合法', () {
    const e = ContentEntry(EntryKind.sentence, {
      'pattern': 'What is this?',
      'zh': '这是什么',
      'unitId': 'u01',
      'knowledgePointId': 'bad',
    });
    expect(validateEntry(e).single.field, 'knowledgePointId');
  });

  test('重复编号', () {
    const a = ContentEntry(EntryKind.unit, {
      'id': 'u01',
      'bookId': 'b',
      'title': 't',
    });
    expect(duplicateIds([a, a]), ['u01']);
    const b = ContentEntry(EntryKind.book, {
      'id': 'u01',
      'stageId': 's',
      'name': 'n',
    });
    expect(duplicateIds([a, b]), isEmpty);
  });
}
