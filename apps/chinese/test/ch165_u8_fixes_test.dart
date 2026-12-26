import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final d = jsonDecode(
    File('assets/tongbian/g3a/chinese-unit8.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  Map<String, dynamic> q(String sec, String id) =>
      ((d[sec]['questions'] as List).cast<Map<String, dynamic>>())
          .firstWhere((e) => e['id'] == id);

  const expected = <String, String>{
    'sfx2': '皆',
    'sfx10': '资',
    'sfx19': '硝',
    'sfx20': '危',
    'sfx35': '侦',
    'sfw25_40': '耳闻目睹',
    'tr19': '均',
    'tr35': '瞅',
    'tr39': '睹',
    'tr40': '睁',
    'tr45': '呆',
    'tr46': '眨',
    'tr49': '留',
    'tr51': '奋',
  };

  expected.forEach((id, ans) {
    test('CH-165 unit8 $id 按第二轮结论，答案唯一', () {
      final sec = id.startsWith('tr') ? 'stepTransfer' : 'stepSentenceFill';
      final m = q(sec, id);
      final opts = (m['options'] as List).cast<String>();
      expect(opts[m['answerIndex'] as int], ans);
      expect(opts.toSet().length, opts.length);
      for (final bad in ['咨', '厄', '祯', '钧', '啾', '峥', '杲', '榴', '夯']) {
        expect(opts.contains(bad), isFalse);
      }
    });
  });

  test('有目共睹 / 硝石做火药 已移除，tr39 与 sfw25_40 不重复', () {
    final raw = jsonEncode(d);
    expect(raw.contains('有目共'), isFalse);
    expect(raw.contains('做火药'), isFalse);
    expect(q('stepTransfer', 'tr39')['sentence'],
        isNot(q('stepSentenceFill', 'sfw25_40')['sentence']));
  });
}
