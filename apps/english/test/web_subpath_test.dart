import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// WBS 24.1：英语 Web 版按 hub 子路径契约（hub-contract §6.1）发布的自查。
/// 契约条件 1：base 标签使用 FLUTTER_BASE_HREF 占位；条件 2：不使用以 / 开头的绝对资源路径。
void main() {
  List<File> dartFiles() =>
      Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();

  test('web/index.html 的 base 标签由构建脚本注入', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains(r'<base href="$FLUTTER_BASE_HREF">'));
  });

  test('lib 下没有以 / 开头的资源路径', () {
    final pattern = RegExp(
      r'''(AssetSource|AssetImage|Image\.asset|loadString|Image\.network)\(\s*['"]/''',
    );
    final bad = [
      for (final f in dartFiles())
        if (pattern.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(bad, isEmpty);
  });

  test('lib 下没有写死 /english/ 的路径', () {
    final bad = [
      for (final f in dartFiles())
        if (f.readAsStringSync().contains("'/english/")) f.path,
    ];
    expect(bad, isEmpty);
  });
}
