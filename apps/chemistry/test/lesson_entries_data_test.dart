import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('课内专用玩法入口来自目录数据 entries（H-4）', () {
    final c = parseChemistryCatalog('''
{"idPrefix":"x.v9.","dropPoint":"u01.k001","lessons":[
 {"id":"u01.l1","title":"甲","kind":"lesson",
  "entries":[{"kind":"drop","label":"甲入口","introTitle":"讲解"}]}]}
''');
    final e = c.lessons.single.entries.single;
    expect(e.kind, 'drop');
    expect(e.label, '甲入口');
    expect(e.introTitle, '讲解');
  });

  test('entries 元素不合法时抛 FormatException', () {
    expect(
      () => parseChemistryCatalog(
        '{"idPrefix":"","dropPoint":"","lessons":[{"id":"u01.l1","title":"t","kind":"lesson","entries":[{"kind":1}]}]}',
      ),
      throwsFormatException,
    );
  });
}
