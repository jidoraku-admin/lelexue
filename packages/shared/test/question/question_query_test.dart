import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_query.dart';

Map<String, dynamic> q(String id,
        {String status = 'published',
        int grade = 7,
        String unit = 'u01',
        int d = 2,
        int? level,
        String type = 'math.choice',
        List<String> kp = const ['math.g7.v1.u01.k001']}) =>
    {
      'id': id,
      'subject': 'math',
      'stage': 'junior',
      'grade': grade,
      'volume': 1,
      'unit': unit,
      'knowledgePoints': kp,
      'itemType': type,
      'difficulty': d,
      if (level != null) 'level': level,
      'version': 3,
      'status': status,
    };

void main() {
  final items = [
    for (var i = 1; i <= 25; i++) q('m.$i'),
    q('m.draft', status: 'draft'),
    q('m.u2', unit: 'u02', kp: ['math.g7.v1.u02.k001']),
    q('m.hard', d: 5, level: 3),
  ];

  test('search 默认只返回 published，并按 id 稳定分页', () {
    final p0 = searchQuestions(items, const QuestionFilter(unit: 'u01'));
    expect(p0.total, 26);
    expect(p0.items.length, 20);
    expect(p0.hasMore, isTrue);
    final p1 =
        searchQuestions(items, const QuestionFilter(unit: 'u01'), page: 1);
    expect(p1.items.length, 6);
    expect(p1.hasMore, isFalse);
    expect(p0.items.any((e) => e['id'] == 'm.draft'), isFalse);
  });

  test('search 可按状态、知识点、层级过滤；越界页为空', () {
    expect(
        searchQuestions(items, const QuestionFilter(status: 'draft')).total, 1);
    expect(
        searchQuestions(items,
                const QuestionFilter(knowledgePoint: 'math.g7.v1.u02.k001'))
            .items
            .single['id'],
        'm.u2');
    expect(searchQuestions(items, const QuestionFilter(level: 3)).total, 1);
    expect(searchQuestions(items, const QuestionFilter(), page: 99).items,
        isEmpty);
  });

  test('search 参数非法抛错', () {
    expect(() => searchQuestions(items, const QuestionFilter(), page: -1),
        throwsArgumentError);
    expect(() => searchQuestions(items, const QuestionFilter(), pageSize: 0),
        throwsArgumentError);
  });

  test('pickForSession 只取 published、遵守难度与单元规则、同种子可复现', () {
    const rule = PickRule(unit: 'u01', maxDifficulty: 3, count: 8, seed: 42);
    final a = pickForSession(items, rule);
    final b = pickForSession(items, rule);
    expect(a, b);
    expect(a.length, 8);
    expect(a.toSet().length, 8);
    expect(a.any((r) => r.id == 'm.draft' || r.id == 'm.hard'), isFalse);
    expect(a.first.version, 3);
    final c = pickForSession(items,
        const PickRule(unit: 'u01', maxDifficulty: 3, count: 8, seed: 7));
    expect(c, isNot(a));
  });

  test('pickForSession 知识点任一命中；不足 count 返回全部', () {
    final r = pickForSession(
        items,
        const PickRule(
            knowledgePoints: ['math.g7.v1.u02.k001'], count: 10));
    expect(r.map((e) => e.id), ['m.u2']);
    expect(pickForSession(items, const PickRule(count: 0)), isEmpty);
  });
}
