import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

Map<String, dynamic> base() => {
      'id': 'math.g3a.u01.i001',
      'subject': 'math',
      'stage': 'primary',
      'grade': 3,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['math.g3a.u01.k001'],
      'itemType': 'math.observe_choice',
      'difficulty': 2,
      'stem': {'text': '从正面看是几个？'},
      'options': [
        {'text': '2'},
        {'text': '3'},
      ],
      'answer': {'kind': 'choice', 'index': 1},
      'source': {'origin': 'original'},
      'version': 1,
      'status': 'draft',
    };

Map<String, dynamic> published() => base()
  ..['status'] = 'published'
  ..['explanation'] = {'text': '数一数。'}
  ..['review'] = {
    'reviewer': 'r1',
    'result': 'pass',
    'reviewedAt': '2026-12-05T00:00:00Z'
  };

const reg = {'math.observe_choice': 'choice'};

List<String> rules(List<QuestionIssue> l) => l.map((e) => e.rule).toList();

void main() {
  test('合法草稿与已发布题无错误', () {
    expect(validateQuestion(base(), registry: reg), isEmpty);
    expect(validateQuestion(published(), registry: reg), isEmpty);
  });

  test('V1 缺字段，发布加检 explanation/review', () {
    final q = base()..remove('stem');
    expect(rules(validateQuestion(q)), contains('V1'));
    final p = published()
      ..remove('review')
      ..remove('explanation');
    expect(validateQuestion(p).where((e) => e.rule == 'V1').length, 2);
  });

  test('V2 V3 V4 取值与相容', () {
    final q = base()
      ..['subject'] = 'art'
      ..['grade'] = 13
      ..['volume'] = 3
      ..['difficulty'] = 0;
    expect(rules(validateQuestion(q)), containsAll(['V2', 'V3']));
    expect(rules(validateQuestion(base()..['stage'] = 'junior')), contains('V4'));
  });

  test('V5 知识点格式与前缀', () {
    expect(rules(validateQuestion(base()..['knowledgePoints'] = [])),
        contains('V5'));
    expect(
        rules(validateQuestion(
            base()..['knowledgePoints'] = ['math.g3.v1.u01.k001'])),
        isNot(contains('V5'))); // 0029 第 4 条正式编码，数学、化学现行数据均用此式
    expect(
        rules(validateQuestion(
            base()..['knowledgePoints'] = ['chemistry.g9.v1.u01.k001'])),
        contains('V5')); // 前缀与 subject=math 不一致
    expect(
        rules(validateQuestion(
            base()..['knowledgePoints'] = ['math.g3.v3.u01.k001'])),
        contains('V5'));
    expect(
        rules(validateQuestion(
            base()..['knowledgePoints'] = ['english.g3a.u01.k001'])),
        contains('V5'));
  });

  test('V6 V9 题型登记与 kind 一致', () {
    expect(
        rules(validateQuestion(base()..['itemType'] = 'math.x', registry: reg)),
        contains('V6'));
    final q = base()..['answer'] = {'kind': 'text', 'accepted': ['a']};
    expect(rules(validateQuestion(q, registry: reg)), contains('V9'));
  });

  test('V7 V8 题干、选项、索引', () {
    expect(rules(validateQuestion(base()..['stem'] = {})), contains('V7'));
    expect(
        rules(validateQuestion(
            base()..['answer'] = {'kind': 'choice', 'index': 5})),
        contains('V8'));
    expect(
        rules(validateQuestion(base()..['options'] = [
          {'text': 'a'}
        ])),
        contains('V8'));
    expect(
        rules(validateQuestion(base()..['options'] = [
          {'text': 'a'},
          {'text': 'a'}
        ])),
        contains('V8'));
    final seq = base()
      ..['options'] = [
        {'id': 'a', 'text': '1'},
        {'id': 'b', 'text': '2'}
      ]
      ..['answer'] = {
        'kind': 'sequence',
        'order': ['a', 'c']
      };
    expect(rules(validateQuestion(seq)), contains('V8'));
  });

  test('V10 text 答案', () {
    final q = base()
      ..remove('options')
      ..['answer'] = {
        'kind': 'text',
        'accepted': ['']
      };
    expect(rules(validateQuestion(q)), contains('V10'));
  });

  test('V11 资源清单仅发布时检查', () {
    final p = published()..['stem'] = {'image': 'img1'};
    expect(rules(validateQuestion(p, assetIds: {})), contains('V11'));
    expect(validateQuestion(p, assetIds: {'img1'}), isEmpty);
    final d = base()..['stem'] = {'image': 'img1'};
    expect(validateQuestion(d, assetIds: {}), isEmpty);
  });

  test('V12 重复 (subject,id,version)', () {
    expect(validateUniqueness([base(), base()]).single.rule, 'V12');
    expect(validateUniqueness([base(), base()..['version'] = 2]), isEmpty);
  });

  test('V13 状态机', () {
    expect(
        validateTransition(base(), base()..['status'] = 'pending_review'),
        isEmpty);
    expect(
        rules(validateTransition(base(), base()..['status'] = 'published')),
        contains('V13'));
    expect(
        rules(validateTransition(
            published()..['status'] = 'retired', published())),
        contains('V13'));
  });

  test('V14 发布审核记录', () {
    final p = published()..['review'] = {'reviewer': ' ', 'result': 'reject'};
    expect(validateQuestion(p).where((e) => e.rule == 'V14').length, 2);
  });

  test('V15 已发布修改须递增版本', () {
    final back = published()..['status'] = 'pending_review';
    expect(rules(validateTransition(published(), back)), contains('V15'));
    expect(validateTransition(published(), back..['version'] = 2), isEmpty);
    final edited = published()..['stem'] = {'text': '改'};
    expect(rules(validateTransition(published(), edited)), contains('V15'));
  });

  test('返回全部错误而非首条', () {
    final q = base()
      ..['grade'] = 99
      ..['difficulty'] = 9
      ..['stem'] = {};
    expect(validateQuestion(q).length, greaterThanOrEqualTo(3));
  });
}
