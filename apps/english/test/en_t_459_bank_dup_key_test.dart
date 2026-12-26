import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459：题库 JSON 任何对象里都不得出现重复键（jsonDecode 会静默吞掉后者）。
List<String> findDuplicateKeys(String src) {
  final dups = <String>[];
  final stack = <Object>[]; // Set<String> 表示对象，List 表示数组
  var i = 0;
  String readString() {
    final b = StringBuffer();
    i++; // 开头引号
    while (src[i] != '"') {
      if (src[i] == r'\') {
        b.write(src[i]);
        i++;
      }
      b.write(src[i]);
      i++;
    }
    i++;
    return b.toString();
  }

  while (i < src.length) {
    final c = src[i];
    if (c == '{') {
      stack.add(<String>{});
      i++;
    } else if (c == '[') {
      stack.add(<Object>[]);
      i++;
    } else if (c == '}' || c == ']') {
      stack.removeLast();
      i++;
    } else if (c == '"') {
      final s = readString();
      var j = i;
      while (j < src.length && ' \n\r\t'.contains(src[j])) {
        j++;
      }
      if (j < src.length && src[j] == ':' && stack.isNotEmpty) {
        final top = stack.last;
        if (top is Set<String> && !top.add(s)) dups.add(s);
      }
    } else {
      i++;
    }
  }
  return dups;
}

void main() {
  test('检测器能发现重复键', () {
    expect(findDuplicateKeys('{"a":1,"a":2}'), ['a']);
    expect(findDuplicateKeys('[{"a":1},{"a":2}]'), isEmpty);
  });

  test('pep 题库文件任何对象里都没有重复键', () {
    final dir = Directory('assets/data/pep/question_bank');
    final files = dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'));
    expect(files, isNotEmpty);
    final bad = <String>[];
    for (final f in files) {
      final d = findDuplicateKeys(f.readAsStringSync());
      if (d.isNotEmpty) bad.add('${f.path}: $d');
    }
    expect(bad, isEmpty);
  });
}
