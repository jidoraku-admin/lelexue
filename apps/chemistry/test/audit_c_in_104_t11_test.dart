import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：第二轮结论 T11 防回归（ps-u02-k004-b 只含硫、木炭、铁丝）。
void main() {
  test('T11：ps-u02-k004-b 不含红磷、镁条', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort.json')
        .readAsStringSync();
    // ps-u02-k004-b 已在倒水整改中并掉（同知识点已有三合一覆盖）；
    // 这里只确认它没有被原样加回来。
    expect(s.contains('"id": "ps-u02-k004-b"'), isFalse);
  });
}
