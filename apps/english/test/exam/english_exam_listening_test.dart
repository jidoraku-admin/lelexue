import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/exam.dart';

// 英语听音题：录音文件必须真的在包里，且在「确认读对」词表里（verified / regenerated_verified）；
// 选项里没有故意读错的词；知识点在 spec 内。
void main() {
  const dir = 'assets/data/exam';
  final spec = parseExamSpec(File('$dir/english-pep-g3a-exam-spec.json').readAsStringSync());
  final known = {for (final u in spec.units) for (final p in u.points) p.kpId: u.unitId};
  final verified = (jsonDecode(File('../../docs/data/english-audio-verified-2026-12-30.json').readAsStringSync())
      as Map<String, dynamic>)['normal'] as Map<String, dynamic>;
  final files = [
    for (var u = 1; u <= 6; u++) '$dir/en-pep-g3a-unit0$u-exam-listening-items.json',
  ].where((f) => File(f).existsSync());
  final items = <Map<String, dynamic>>[
    for (final f in files)
      ...(jsonDecode(File(f).readAsStringSync())['items'] as List).cast<Map<String, dynamic>>(),
  ];

  test('有听音题', () => expect(items.length, greaterThanOrEqualTo(20)));

  test('录音在包里且已确认读对；答案是录音读的词；知识点属于所在单元', () {
    for (final it in items) {
      final id = it['id'] as String;
      final params = it['params'] as Map<String, dynamic>;
      final audio = params['audio'] as String;
      expect(File('assets/$audio').existsSync(), isTrue, reason: '$id $audio');
      final word = params['audioLabel'] as String;
      expect(['verified', 'regenerated_verified'], contains(verified[word]), reason: '$id $word');
      final opts = [for (final o in it['options'] as List) (o as Map)['text'] as String];
      expect(opts[(it['answer'] as Map)['index'] as int], word, reason: id);
      expect(opts.toSet().length, opts.length, reason: id);
      for (final k in (it['knowledgePoints'] as List).cast<String>()) {
        expect(known[k], it['unit'], reason: '$id $k');
      }
    }
    expect({for (final i in items) i['id']}.length, items.length);
  });
}
