import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/report_entry.dart';

void main() {
  test('课程 id 里取出单元号', () {
    expect(chemFeedbackUnit('chemistry.g9.v1.u02.l1'), '2');
    expect(chemFeedbackUnit('chemistry.g9.v1.u10.l3'), '10');
    expect(chemFeedbackUnit('x'), isNull);
    expect(chemFeedbackUnit(null), isNull);
  });

  test('反馈目标标识：只含服务端收的字符，同标题稳定一致，带课编号', () {
    final ok = RegExp(r'^[A-Za-z0-9_.:\-]{1,64}$');
    final a = chemFeedbackTargetId('课题1 我们周围的空气', 'chemistry.g9.v1.u02.l1');
    expect(ok.hasMatch(a), isTrue);
    expect(a, startsWith('chemistry.g9.v1.u02.l1:p'));
    expect(chemFeedbackTargetId('课题1 我们周围的空气', 'chemistry.g9.v1.u02.l1'), a);
    expect(chemFeedbackTargetId('查错 e1', null), startsWith('chem:p'));
    expect(chemFeedbackTargetId('E2_h2o2', null), 'E2_h2o2');
    expect(chemFeedbackTargetId('课' * 80, 'x' * 60).length, lessThanOrEqualTo(64));
  });

  test('有题号时目标标识就是题号，题号不合规则退回页面短码', () {
    expect(chemFeedbackTargetId('配对', 'chemistry.g9.v1.u02.l1', questionId: 'f02-q3'), 'f02-q3');
    final bad = chemFeedbackTargetId('配对', 'chemistry.g9.v1.u02.l1', questionId: '题 3');
    expect(bad.startsWith('chemistry.g9.v1.u02.l1:p'), isTrue);
  });
}
