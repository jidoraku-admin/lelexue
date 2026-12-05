import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/batch_import.dart';
import 'package:lelexue_english/domain/content_entry.dart';

void main() {
  test('合法词汇表导入（制表符）', () {
    final r = importTable(
      EntryKind.word,
      'en\tzh\tunitId\tpage\ncat\t猫\tu01\t4\ndog\t狗\tu01\t5\n',
    );
    expect(r.ok, isTrue);
    expect(r.entries.length, 2);
    expect(r.entries.first.fields['zh'], '猫');
  });

  test('逗号分隔与引号内逗号', () {
    final r = importTable(
      EntryKind.word,
      'en,zh,unitId,page\n"hello, there",你好,u01,3',
    );
    expect(r.entries.single.fields['en'], 'hello, there');
  });

  test('错误行带行号，空行不影响行号', () {
    final r = importTable(
      EntryKind.word,
      'en,zh,unitId,page\ncat,猫,u01,4\n\ndog,,u01,x',
    );
    expect(r.entries.length, 1);
    expect(r.errors.every((e) => e.row == 4), isTrue);
    expect(r.errors.map((e) => e.error.field), containsAll(['zh', 'page']));
  });

  test('表头缺列与空表', () {
    expect(importTable(EntryKind.word, 'en,zh\ncat,猫').ok, isFalse);
    expect(importTable(EntryKind.word, '  \n').ok, isFalse);
  });

  test('列数多于表头报错', () {
    final r = importTable(EntryKind.word, 'en,zh,unitId,page\ncat,猫,u01,4,x');
    expect(r.errors.single.error.field, '列数');
  });
}
