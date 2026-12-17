import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_chinese/data/progress_sync.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-69-d：进度键与单元码带版本与册，旧键、旧码兼容并迁移。
void main() {
  final a = UserId('stu-a');
  ProgressKey k(String scope) =>
      ProgressKey(subject: SubjectCode.chinese, userId: a, scope: scope);
  const legacy = '{"version":1,"completedSteps":["match"]}';

  test('缺省册：旧键进度读到并迁入新键，旧键保留', () async {
    final s = InMemoryProgressStorage();
    await s.write(k('unit1.progress'), legacy);
    final repo = ChineseProgressRepository(s, userId: a);
    expect((await repo.load(1)).completedSteps, {'match'});
    expect(await s.read(k('tongbian.g3a.unit1.progress')), legacy);
    expect(await s.read(k('unit1.progress')), legacy);
    await repo.completeStep(1, 'radical');
    expect((await repo.load(1)).completedSteps, {'match', 'radical'});
  });

  test('新键已有值时不被旧键覆盖', () async {
    final s = InMemoryProgressStorage();
    await s.write(k('unit1.progress'), legacy);
    await s.write(
      k('tongbian.g3a.unit1.progress'),
      '{"version":1,"completedSteps":["radical"]}',
    );
    final repo = ChineseProgressRepository(s, userId: a);
    expect((await repo.load(1)).completedSteps, {'radical'});
  });

  test('其他册不读旧键，且与缺省册互不串', () async {
    final s = InMemoryProgressStorage();
    await s.write(k('unit1.progress'), legacy);
    final other = ChineseProgressRepository(
      s,
      userId: a,
      edition: 'tongbian',
      volume: 'g3b',
    );
    expect((await other.load(1)).completedSteps, isEmpty);
    await other.completeStep(1, 'story');
    expect((await other.load(1)).completedSteps, {'story'});
    expect(
      (await ChineseProgressRepository(s, userId: a).load(1)).completedSteps,
      {'match'},
    );
  });

  test('单元码带版本与册，旧码仍可生成', () {
    expect(chineseProgressUnitCode(3), 'chinese:tongbian:g3a:u3');
    expect(
      chineseProgressUnitCode(3, edition: 'tongbian', volume: 'g3b'),
      'chinese:tongbian:g3b:u3',
    );
    expect(legacyChineseProgressUnitCode(3), 'chinese:u3');
  });

  test('过长时用稳定哈希，不截断且不同册不重名', () {
    String code(String vol) => chineseProgressUnitCode(
      12,
      edition: 'very-long-edition-name',
      volume: vol,
    );
    expect(code('grade3-volume-a').length, lessThanOrEqualTo(32));
    expect(code('grade3-volume-a'), isNot(code('grade3-volume-b')));
    expect(code('grade3-volume-a'), code('grade3-volume-a'));
  });

  test('上传载荷使用所属版本与册的单元码', () async {
    final got = <http.Request>[];
    final s = ChineseProgressSync(
      userId: 'u1',
      sessionToken: () => 'tok',
      baseUrl: 'https://dp.example.com/',
      edition: 'tongbian',
      volume: 'g3b',
      client: MockClient((r) async {
        got.add(r);
        return http.Response('{}', 200);
      }),
    );
    await s.sync(1, {'match'});
    expect(jsonDecode(got.single.body)['unit'], 'chinese:tongbian:g3b:u1');
  });
}
