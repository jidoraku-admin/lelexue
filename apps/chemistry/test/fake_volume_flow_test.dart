// 换册自动测试（S-54-a、决定 0082）：一份自编的假册（test/fixtures/fake_volume，
// 1 单元 2 课）只靠数据走通：选册 → 学 → 练 → 闯 → 进度分册。以后改坏「只换数据就能换册」会在这里报错。
// 假册只存在于测试：用叠加资源包注入，不进 pubspec。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle, ByteData;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart';
import 'package:lelexue_chemistry/learn/challenge_progress.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/progress_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

const _fx = 'test/fixtures/fake_volume';
const _root = 'assets/fake/g9b';

String _fixture(String name) => File('$_fx/$name').readAsStringSync();

/// 版本总表 = 真实的 editions.json 再加一个假版本（和 hub 看到的一样来自数据）。
String _editionsWithFake() {
  final real = jsonDecode(
    File('assets/editions.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final extra =
      jsonDecode(_fixture('editions_extra.json')) as Map<String, dynamic>;
  extra['catalog'] = 'fake/g9b/catalog.json';
  (real['editions'] as List).add({
    'code': 'fake',
    'name': '假版本',
    'grades': [
      {
        'grade': 9,
        'name': '九年级',
        'stage': 'junior',
        'volumes': [extra],
      },
    ],
  });
  return jsonEncode(real);
}

/// 假册文件放在叠加层，其余一律交给真实资源包。
class _Overlay extends AssetBundle {
  _Overlay(this.parent)
    : files = {
        'assets/editions.json': _editionsWithFake(),
        '$_root/data/chemistry_catalog.json': _fixture('catalog.json'),
        '$_root/data/chemistry_units.json': _fixture('units.json'),
        '$_root/data/chemistry_unit1_questions.json': _fixture(
          'questions.json',
        ),
        '$_root/learn/unit01.json': _fixture('learn_unit01.json'),
        '$_root/data/recipes.json': _fixture('recipes.json'),
      };

  final AssetBundle parent;
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) return parent.load(key);
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      files[key] ?? parent.loadString(key, cache: cache);

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

Widget _app(ProgressStorage storage, {String? edition, String? volume}) =>
    MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('fake-volume'),
        subject: SubjectCode.chemistry,
        onExit: () {},
        storage: storage,
        edition: edition,
        volume: volume,
      ),
    );

ProgressKey _key(String scope) => ProgressKey(
  subject: SubjectCode.chemistry,
  userId: UserId('fake-volume'),
  scope: scope,
);

void main() {
  setUp(() {
    setChemistryBundleForTest(_Overlay(defaultChemistryBundleForTest));
  });
  tearDown(() {
    setChemistryBundleForTest(null);
    ChemistryEdition.reset();
  });

  test('选册：editions.json 里解析得到假册；未知册回落缺省册，不报错', () {
    final eds = ChemistryEditions.parse(_editionsWithFake());
    expect(eds.volumes.map((v) => '${v.edition}/${v.volume}'), [
      '${eds.defaultEdition}/${eds.defaultVolume}',
      'fake/g9b',
    ]);
    final fake = eds.resolve('fake', 'g9b');
    expect(fake.label, '假版本 · 九年级下册');
    expect(fake.idPrefix, 'chemistry.g9.v2.');
    // 只传一半、或传不存在的册：回落缺省册。
    expect(eds.resolve('fake', null).volume, eds.defaultVolume);
    expect(eds.resolve('nope', 'g9z').edition, eds.defaultEdition);
    // 装入后：路径、id 前缀、是否缺省册都随之变化。
    eds.install('fake', 'g9b');
    expect(chemistryAssetPath('data/x.json'), 'assets/fake/g9b/data/x.json');
    expect(chemistryFullId('u01.k001'), 'chemistry.g9.v2.u01.k001');
    expect(ChemistryEdition.current.isDefault, isFalse);
    eds.install(null, null);
    expect(ChemistryEdition.current.isDefault, isTrue);
  });

  test('进度分册：缺省册沿用旧键（旧进度可读），新册用带版本与册的键', () async {
    final storage = InMemoryProgressStorage();
    final eds = ChemistryEditions.parse(_editionsWithFake());
    // 缺省册：先按旧键写一份进度（相当于升级前已有的数据）。
    eds.install(null, null);
    await LearnProgress(
      storage: storage,
      userId: UserId('fake-volume'),
    ).markLearned('u01.l1');
    expect(await storage.read(_key('learn')), isNotNull);

    // 切到假册：读不到旧册的进度，写入落在另一把键上。
    eds.install('fake', 'g9b');
    final fakeLearn = LearnProgress(
      storage: storage,
      userId: UserId('fake-volume'),
    );
    await fakeLearn.load();
    expect(fakeLearn.isLearned('u01.l1'), isFalse);
    await fakeLearn.markLearned('u01.l2');
    expect(await storage.read(_key('learn.fake.g9b')), isNotNull);
    await ChallengeProgress(
      storage: storage,
      userId: UserId('fake-volume'),
    ).load();
    final scoring = ChemistryScoring(userId: UserId('fake-volume'));
    await ChemistryProgressRepository(
      storage: storage,
      userId: UserId('fake-volume'),
    ).save(scoring);
    expect(await storage.read(_key('progress.fake.g9b')), isNotNull);
    expect(await storage.read(_key('progress')), isNull);

    // 回到缺省册：旧键仍是原样，没有被新册写坏。
    eds.install(null, null);
    final back = LearnProgress(storage: storage, userId: UserId('fake-volume'));
    await back.load();
    expect(back.isLearned('u01.l1'), isTrue);
    expect(back.isLearned('u01.l2'), isFalse);
  });

  testWidgets('假册：选册进入 → 学 → 练 → 闯，进度只写在假册的键上', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = InMemoryProgressStorage();
    await tester.pumpWidget(_app(storage, edition: 'fake', volume: 'g9b'));

    // 选到：单元与课来自假册目录，不是缺省册。
    // 单元页列出本册的课；进到课页再看学/练/闯。
    await findInEntry(tester, find.byKey(const Key('chem-lesson-u01.l2')));
    expect(find.textContaining('假课一'), findsWidgets);
    expect(find.textContaining('假课二'), findsWidgets);
    expect(find.textContaining('物质的变化和性质'), findsNothing);
    final learn = find.byKey(const Key('chem-lesson-u01.l1-learn'));
    await findInEntry(tester, learn);
    expect(find.textContaining('假课一'), findsWidgets);
    expect(find.textContaining('物质的变化和性质'), findsNothing);

    // 学：先学后练，学完才开放练习。
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-practice-locked')),
      findsOneWidget,
    );
    await tester.tap(learn);
    await tester.pumpAndSettle();
    expect(find.textContaining('假现象'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      final next = find.byKey(const Key('learn-next'));
      if (next.evaluate().isEmpty) break;
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(await storage.read(_key('learn.fake.g9b')), isNotNull);
    expect(await storage.read(_key('learn')), isNull);
  });

  testWidgets('假册：练（选择题）与闯（实验配方）入口都能进', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 把假册的课先标为已学，直接看练与闯的入口。
    final storage = InMemoryProgressStorage();
    ChemistryEditions.parse(_editionsWithFake()).install('fake', 'g9b');
    await LearnProgress(
      storage: storage,
      userId: UserId('fake-volume'),
    ).markLearned('u01.l1');
    ChemistryEdition.reset();

    await tester.pumpWidget(_app(storage, edition: 'fake', volume: 'g9b'));
    // 练：课已学，练习入口开放，题目来自假册题库。
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-practice-locked')),
      findsNothing,
    );
    final quiz = find.textContaining('假题组');
    await findInEntry(tester, quiz);
    await tester.tap(quiz.first);
    await tester.pumpAndSettle();
    expect(find.textContaining('假题一'), findsOneWidget);
    await tester.tap(find.text('没有'));
    await tester.pumpAndSettle();
    expect(find.textContaining('还是水'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    final challenge = find.byKey(const Key('chem-lesson-u01.l1-challenge'));
    await findInEntry(tester, challenge);
    await tester.tap(challenge);
    await tester.pumpAndSettle();
    expect(find.textContaining('假配方'), findsWidgets);
  });

  test('单元考：假册能走通单元考', skip: '化学还没有考试接入（只有数据文件）；接入后补，依赖 #8716（S-82-c）', () {});
}
