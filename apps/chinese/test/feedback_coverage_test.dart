import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-135：每个用 LessonScaffold 的页面都必须挂报告问题入口（防止新页漏挂）。
void main() {
  test('所有 LessonScaffold 页面都传了 report 入口', () {
    final missing = <String>[];
    for (final f in Directory('lib/ui').listSync().whereType<File>()) {
      if (!f.path.endsWith('_page.dart')) continue;
      final s = f.readAsStringSync();
      final scaffolds = RegExp(r'LessonScaffold\(').allMatches(s).length;
      final reports = RegExp(r'report:\s*chineseReportButton\(')
          .allMatches(s)
          .length;
      if (scaffolds > reports) missing.add(f.path);
    }
    expect(missing, isEmpty, reason: '缺入口：$missing');
  });
}
