import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

String _json(String ed, String vol) => '''
{"editionId":"$ed","volume":"$vol","midtermUnitIds":["u01"],
 "units":[{"unitId":"u01","title":"一","points":[{"kpId":"k1","name":"n","lessonId":"l1"}]},
          {"unitId":"u02","title":"二","points":[{"kpId":"k2","name":"n","lessonId":"l2"}]}]}''';

void main() {
  test('按版本＋册读取配置：换册只换数据；文件与请求的册不符时拒绝', () async {
    final src = JsonExamSpecSource((e, v) async => _json(e, v));
    final a = await src.load(editionId: 'pep', volume: 'g3a');
    final b = await src.load(editionId: 'pep', volume: 'g3b');
    expect(a.bookId, 'pep-g3a');
    expect(b.bookId, 'pep-g3b');
    final wrong = JsonExamSpecSource((e, v) async => _json('pep', 'g3a'));
    expect(() => wrong.load(editionId: 'pep', volume: 'g3b'), throwsFormatException);
  });

  test('成绩按册隔离：三上的期中成绩不会出现在三下；不给册标识时沿用旧键', () async {
    final s = InMemoryProgressStorage();
    ExamHistoryStore st(String? book) =>
        ExamHistoryStore(storage: s, subject: SubjectCode.math, userId: UserId('zz'), bookId: book);
    const at = ExamAttempt(seed: 1, takenAt: 't', score: 90, questionIds: ['q'], kp: {});
    await st('pep-g3a').saveAttempt(const ExamScope.midterm(), at);
    expect((await st('pep-g3a').load(const ExamScope.midterm())).attempts, hasLength(1));
    expect((await st('pep-g3b').load(const ExamScope.midterm())).attempts, isEmpty);
    expect((await st(null).load(const ExamScope.midterm())).attempts, isEmpty);
  });
}
