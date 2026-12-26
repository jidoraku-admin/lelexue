import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// C-IN-104：第二轮结论 T11 防回归（ps-u02-k004-b 只含硫、木炭、铁丝）。
void main() {
  test('T11：ps-u02-k004-b 不含红磷、镁条', () {
    final s = File('assets/rj/g9a/data/chemistry_pour_sort.json')
        .readAsStringSync();
    final a = s.indexOf('"id": "ps-u02-k004-b"');
    final b = s.indexOf('"id": "ps-u02-k007-b"');
    final txt = s.substring(a, b);
    expect(txt.contains('红磷'), isFalse);
    expect(txt.contains('镁'), isFalse);
    expect(txt.contains('铁丝'), isTrue);
    expect(txt.contains('木炭'), isTrue);
  });
}
