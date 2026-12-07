import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-h：五科审核流程走查（review-publish-spec.md 第 2 节）。
/// 每科走完：提交 → 自动校验 → 审核退回 → 修复 → 通过发布 → 修改 → 下线。
class Subj {
  const Subj(this.name, this.stage, this.grade, this.type);
  final String name, stage, type;
  final int grade;
}

const subjects = [
  Subj('math', 'primary', 3, 'math.observe_choice'),
  Subj('chinese', 'primary', 3, 'chinese.fill_word'),
  Subj('english', 'primary', 3, 'english.choose'),
  Subj('physics', 'junior', 8, 'physics.concept_choice'),
  Subj('chemistry', 'junior', 9, 'chemistry.concept_choice'),
];

Map<String, dynamic> q(Subj s, String status,
        {int version = 1, Map<String, dynamic>? review, String no = '001'}) =>
    {
      'id': '${s.name}.g${s.grade}a.u01.i$no',
      'subject': s.name,
      'stage': s.stage,
      'grade': s.grade,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['${s.name}.g${s.grade}a.u01.k001'],
      'itemType': s.type,
      'difficulty': 2,
      'stem': {'text': '题干'},
      'options': [
        {'text': 'A'},
        {'text': 'B'},
      ],
      'answer': {'kind': 'choice', 'index': 1},
      'explanation': {'text': '解析'},
      'source': {'origin': 'original'},
      'version': version,
      'status': status,
      if (review != null) 'review': review,
    };

const pass = {
  'reviewer': 'r1',
  'result': 'pass',
  'reviewedAt': '2026-12-07T00:00:00Z'
};

List<String> rules(List<QuestionIssue> l) => l.map((e) => e.rule).toList();

void main() {
  for (final s in subjects) {
    test('${s.name}：审核全流程走查', () {
      final reg = {s.type: 'choice'};
      List<String> check(Map<String, dynamic> x) =>
          rules(validateQuestion(x, registry: reg));

      // 1. 提交与自动校验：草稿无错，批内唯一。
      final draft = q(s, 'draft');
      expect(check(draft), isEmpty);
      expect(validateUniqueness([draft, q(s, 'draft', no: '002')]), isEmpty);

      // 2. 进入审核。
      final pending = q(s, 'pending_review');
      expect(validateTransition(draft, pending), isEmpty);

      // 3. 审核退回（→ draft）合法；跳过审核直接发布不合法（V13）。
      expect(validateTransition(pending, q(s, 'draft')), isEmpty);
      expect(rules(validateTransition(draft, q(s, 'published', review: pass))),
          contains('V13'));

      // 4. 审核未通过不得发布（V14）。
      final failed = q(s, 'published', review: {...pass, 'result': 'fail'});
      expect(check(failed), contains('V14'));

      // 5. 通过后发布。
      final pub = q(s, 'published', review: pass);
      expect(check(pub), isEmpty);
      expect(validateTransition(pending, pub), isEmpty);

      // 6. 修改已发布题：须回到审核且 version + 1（V15）。
      expect(rules(validateTransition(pub, q(s, 'pending_review'))),
          contains('V15'));
      expect(validateTransition(pub, q(s, 'pending_review', version: 2)),
          isEmpty);

      // 7. 下线后不可再启用（V13）。
      final retired = q(s, 'retired', review: pass);
      expect(validateTransition(pub, retired), isEmpty);
      expect(rules(validateTransition(retired, q(s, 'published', review: pass))),
          contains('V13'));
    });
  }
}
