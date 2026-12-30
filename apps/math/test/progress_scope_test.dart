// MA-49-e：进度键分版本与册、兼容旧键；知识点 id 统一校验。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/kp_id.dart';
import 'package:lelexue_math/learn/learn_state.dart';
import 'package:lelexue_math/learn/practice_position.dart';
import 'package:lelexue_math/learn/wrong_book.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/progress/progress_scope.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

void main() {
  final u = UserId('stu-a');
  ProgressKey k(String scope) =>
      ProgressKey(subject: SubjectCode.math, userId: u, scope: scope);
  final pepG3a = MathProgressScope(edition: 'pep', volume: 'g3a');
  final pepG3b = MathProgressScope(edition: 'pep', volume: 'g3b');

  test('新键带版本与册，旧键不动', () async {
    final s = InMemoryProgressStorage();
    final ledger = XpLedger.restore(xp: 10, awarded: {'a|1'});
    await MathProgressRepository(s, userId: u, scope: pepG3b).save(ledger);
    expect(await s.read(k('progress.pep.g3b')), isNotNull);
    expect(await s.read(k('progress')), isNull);
  });

  test('旧键进度视为人教版三上，换册不串数据', () async {
    final s = InMemoryProgressStorage();
    await s.write(
      k('progress'),
      const MathProgress(xp: 40, awarded: {'a|1'}).toJson(),
    );
    final g3a = await MathProgressRepository(
      s,
      userId: u,
      scope: pepG3a,
    ).load();
    expect(g3a.xp, 40);
    final g3b = await MathProgressRepository(
      s,
      userId: u,
      scope: pepG3b,
    ).load();
    expect(g3b.xp, 0);
    // 迁移：三上保存后写入新键，旧键原样保留；之后读新键。
    await MathProgressRepository(
      s,
      userId: u,
      scope: pepG3a,
    ).save(XpLedger.restore(xp: 70, awarded: {'a|1'}));
    expect(
      (await MathProgressRepository(s, userId: u, scope: pepG3a).load()).xp,
      70,
    );
    expect(MathProgress.tryParse((await s.read(k('progress')))!)!.xp, 40);
  });

  test('已学、练习位置、错题本同样分册并兼容旧键', () async {
    final s = InMemoryProgressStorage();
    await LearnStateRepository(s, userId: u).save({'l1'});
    await PracticePositionRepository(s, userId: u).save({'p': 2});
    await WrongBookRepository(s, userId: u).save({
      'x': {'q1'},
    });
    expect(await LearnStateRepository(s, userId: u, scope: pepG3a).load(), {
      'l1',
    });
    expect(
      await PracticePositionRepository(s, userId: u, scope: pepG3a).load(),
      {'p': 2},
    );
    expect(await WrongBookRepository(s, userId: u, scope: pepG3a).load(), {
      'x': {'q1'},
    });
    expect(
      await LearnStateRepository(s, userId: u, scope: pepG3b).load(),
      isEmpty,
    );
    expect(
      await PracticePositionRepository(s, userId: u, scope: pepG3b).load(),
      isEmpty,
    );
    expect(
      await WrongBookRepository(s, userId: u, scope: pepG3b).load(),
      isEmpty,
    );
  });

  test('版本码、册码非法时报错', () {
    expect(
      () => MathProgressScope(edition: 'PEP', volume: 'g3a'),
      throwsArgumentError,
    );
    expect(
      () => MathProgressScope(edition: 'pep', volume: 'g3.a'),
      throwsArgumentError,
    );
  });

  test('知识点 id 统一校验', () {
    expect(isValidKnowledgePointId('math.g3.v1.u01.k001'), isTrue);
    expect(isValidKnowledgePointId('math.g4.v2.u12.k010'), isTrue);
    // 版本码只许 v1、v2，与服务端一致（MA-204）。
    expect(isValidKnowledgePointId('math.g4.v3.u12.k010'), isFalse);
    expect(isValidKnowledgePointId('math.g3.v10.u01.k001'), isFalse);
    expect(isValidKnowledgePointId('math.g3.v1.u1.k001'), isFalse);
    expect(isValidKnowledgePointId('english.g3.v1.u01.k001'), isFalse);
  });
}
