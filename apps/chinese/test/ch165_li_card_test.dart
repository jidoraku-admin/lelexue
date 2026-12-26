import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-165：第二轮结论，「哩」字卡不得用教材没有的「哩哩啦啦」，改 P87「唧哩哩」。
void main() {
  test('unit7 learn 哩字卡组词用教材词唧哩哩', () {
    final raw = File('assets/tongbian/g3a/chinese-learn-unit7.json')
        .readAsStringSync();
    expect(raw.contains('哩哩啦啦'), isFalse);
    expect(raw.contains('唧哩哩'), isTrue);
  });

  // 第二轮结论：六个描写声音的词组在教材 P88，不是 P87。
  test('unit7 learn 读读描写声音的词语页码为第 88 页', () {
    final raw = File('assets/tongbian/g3a/chinese-learn-unit7.json')
        .readAsStringSync();
    expect(raw.contains('读读描写声音的词语（教材第 88 页）'), isTrue);
    expect(raw.contains('读读描写声音的词语（教材第 87 页）'), isFalse);
  });
}
