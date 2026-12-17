import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-17-a：Web 子路径 /chinese/ 核实（hub-contract 6.1 节第 2、3 条）。
/// check_web_contract.sh 只检查 web/index.html 的 base 标签；语文目前没有 web/，
/// 因此这里静态检查 lib 不使用根绝对路径加载资源、不依赖命名路由或 Uri.base。
List<File> dartFiles() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

void main() {
  test('资源键不以 / 开头，也不是 http 地址', () {
    final key = RegExp(
      '[\'"](/[^\'"\\s]*\\.(json|png|jpg|svg|mp3|wav|ogg))[\'"]',
    );
    for (final f in dartFiles()) {
      expect(key.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
    final all = dartFiles().map((f) => f.readAsStringSync()).join();
    expect(RegExp(r'Image\.network|https?://').hasMatch(all), isFalse);
  });

  test('路由不假设位于根地址：不用命名路由、Uri.base、window.location', () {
    final bad = RegExp(
      r'pushNamed|onGenerateRoute|initialRoute|Uri\.base|window\.location',
    );
    for (final f in dartFiles()) {
      expect(bad.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('资源键带包前缀，hub 内嵌与独立运行都可解析', () {
    final src = File('lib/data/asset_paths.dart').readAsStringSync();
    expect(src, contains('packages/lelexue_chinese/'));
    expect(src, contains("'assets/\$edition/\$volume'"));
  });
}
