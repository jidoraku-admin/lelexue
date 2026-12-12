import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_content.dart';

import 'unit1_fixture.dart';

final e2Questions = loadE2Fixture();

final _kpPattern = RegExp(r'^chemistry\.g\d+\.v\d+\.u\d+\.k\d{3}$');

void main() {
  for (final entry in {
    'E1': e1Questions,
    'E2': e2Questions,
    'E3': e3Questions,
    'E4': e4Questions,
  }.entries) {
    test('${entry.key} 题目结构合法', () {
      expect(entry.value, isNotEmpty);
      for (final q in entry.value) {
        expect(_kpPattern.hasMatch(q.knowledgePointId), isTrue, reason: q.id);
        expect(q.options.length, greaterThanOrEqualTo(2), reason: q.id);
        expect(
          q.answerIndex,
          inInclusiveRange(0, q.options.length - 1),
          reason: q.id,
        );
        expect(
          q.options.toSet().length,
          q.options.length,
          reason: '选项不得重复 ${q.id}',
        );
        expect(q.explanation.trim(), isNotEmpty, reason: q.id);
        expect(q.level, 1, reason: '本切片只含 1★ 识别 ${q.id}');
      }
    });
  }

  test('题目 id 全局唯一', () {
    final ids = [
      ...e1Questions,
      ...e2Questions,
      ...e3Questions,
      ...e4Questions,
    ].map((q) => q.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  // 第二单元每个知识点的 1★ 题目不少于 6 题（设计 docs/product/chemistry.md 第 2 节：1★ 不少于 5 题；
  // 每个知识点设 6 题，留出一题答错的余地）。题少于 5 题时该知识点的 1★ 永远无法达到门槛。
  test('第二单元每个知识点 1★ 题目不少于 6 题', () {
    final all = [
      ...e1Questions,
      ...e2Questions,
      ...e3Questions,
      ...e4Questions,
    ];
    for (final kp in const [
      'chemistry.g9.v1.u02.k001',
      'chemistry.g9.v1.u02.k002',
      'chemistry.g9.v1.u02.k003',
      'chemistry.g9.v1.u02.k004',
    ]) {
      final count = all
          .where((q) => q.knowledgePointId == kp && q.level == 1)
          .length;
      expect(count, greaterThanOrEqualTo(6), reason: kp);
    }
  });
}
