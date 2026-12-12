import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-14-f：化学第三至七单元 drop 题答案分布核对。
/// drop 题至少出现两种不同答案（避免全部同一类别，玩家可盲选），
/// 且每道题 id 在文件内唯一、解析非空。只读 docs/data，不改化学目录。
void main() {
  group('化学 drop 答案分布', () {
    for (var u = 3; u <= 7; u++) {
      test('第$u单元 drop', () {
        final j = jsonDecode(
                File('../../docs/data/chemistry-u$u-drop.json')
                    .readAsStringSync())
            as Map;
        final qs = (j['questions'] as List).cast<Map>();
        final answers = {for (final q in qs) q['answer']};
        expect(answers.length, greaterThanOrEqualTo(2),
            reason: '答案全部相同：$answers');
        final ids = [for (final q in qs) q['id']];
        expect(ids.toSet().length, ids.length);
        for (final q in qs) {
          expect('${q['explanation']}'.trim(), isNotEmpty,
              reason: '${q['id']}');
        }
      });
    }
  });
}
