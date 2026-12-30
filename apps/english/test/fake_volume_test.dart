// 换册自动测试：用一份自编的假册（test/fixtures/fake_volume/，1 单元 2 课，不含教材内容）验证
// 「选到册、单元列表、课列表、学习页、题库、闯关降级、进度分册」，以后改坏了能发现。
// 单元考：英语的整册/单元考试尚未接入运行（见 PR 描述，依赖 #8716 S-82-c），这里只测考场缺数据时的提示。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';
import 'package:lelexue_english/entry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_english/data/english_edition.dart';
import 'package:lelexue_english/data/english_editions.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/question_type_bank.dart';
import 'package:lelexue_english/data/unit_index.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/learn_content.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/exam_hall_page.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:lelexue_english/ui/unit_sentences_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 假册只存在于测试：editions.json 与 assets/pep/g3b/ 从夹具目录读，其他路径照旧。
class _FixtureBundle extends AssetBundle {
  _FixtureBundle(this.parent);

  final AssetBundle parent;
  static const _root = 'test/fixtures/fake_volume/';

  File? _fixture(String key) {
    if (key == 'assets/editions.json') return File('${_root}editions.json');
    const pre = 'assets/pep/g3b/';
    if (key.startsWith(pre)) return File('$_root${key.substring(7)}');
    return null;
  }

  @override
  Future<ByteData> load(String key) async {
    final f = _fixture(key);
    if (f == null) return parent.load(key);
    if (!f.existsSync()) throw FlutterError('fixture missing: $key');
    final b = f.readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(b));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final f = _fixture(key);
    if (f == null) return parent.loadString(key, cache: cache);
    if (!f.existsSync()) throw FlutterError('fixture missing: $key');
    return f.readAsStringSync();
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

Future<void> _useFakeVolume() async {
  debugSetEnglishBundle(_FixtureBundle(rootBundle));
  await ensureEnglishVolume(edition: 'pep', volume: 'g3b');
}

Future<void> _pumpAsync(WidgetTester tester, {int times = 25}) async {
  for (var i = 0; i < times; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  tearDown(() async {
    debugSetEnglishBundle(null);
    await ensureEnglishVolume();
  });

  group('选册', () {
    test('editions.json 合契约：缺省册已发布，未知或未发布的册回落缺省册', () async {
      final editions = EnglishEditions.parse(
        await rootBundle.loadString(EnglishEditions.assetPath),
      );
      expect(
        editions.has(editions.defaultEdition, editions.defaultVolume),
        isTrue,
      );
      final fallback = editions.resolve(edition: 'nope', volume: 'g9z');
      expect(fallback.isDefault, isTrue);
      expect(editions.resolve(edition: null, volume: null).isDefault, isTrue);
      expect(
        editions.resolve(edition: editions.defaultEdition).isDefault,
        isTrue,
      );
    });

    test('只有一册时入口参数缺省就进缺省册，路径保持旧位置', () async {
      final v = await ensureEnglishVolume();
      expect(v.isDefault, isTrue);
      expect(englishEditionBase('assets/data'), 'assets/data/${v.edition}');
      expect(englishProgressScope(), '');
    });

    test('选到假册：路径、索引、册名都来自假册', () async {
      await _useFakeVolume();
      expect(englishVolume.isDefault, isFalse);
      expect(englishEditionBase('assets/data'), 'assets/pep/g3b/data');
      final units = await const UnitIndex().load();
      expect(units, hasLength(1));
      expect(units.single.assetPath, 'assets/pep/g3b/data/unit1.json');
      expect(await const UnitIndex().editionTitle(), contains('假版本'));
    });

    test('假册没有声明的第 1 单元专属内容（概念动画、Boss 奖励）不会带出缺省册的', () async {
      await _useFakeVolume();
      expect(englishConceptUnitAssets, isEmpty);
      expect(englishBossRewards, isEmpty);
    });
  });

  group('入口参数', () {
    testWidgets('buildSubjectEntry 传入假册后进到假册的单元列表；参数缺省回到缺省册', (tester) async {
      SharedPreferences.setMockInitialValues({
        'english.firstExperience.done.v1': true,
      });
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      debugSetEnglishBundle(_FixtureBundle(rootBundle));
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('stu-001'),
            subject: SubjectCode.english,
            onExit: () {},
            edition: 'pep',
            volume: 'g3b',
          ),
        ),
      );
      await _pumpAsync(tester, times: 30);
      expect(englishVolume.volume, 'g3b');
      expect(find.textContaining('Fake Zoo'), findsWidgets);
    });

    testWidgets('入口收到未发布的册时回落缺省册，不白屏', (tester) async {
      SharedPreferences.setMockInitialValues({
        'english.firstExperience.done.v1': true,
      });
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => ensureEnglishVolume(edition: 'pep', volume: 'g3b'),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('stu-001'),
            subject: SubjectCode.english,
            onExit: () {},
            edition: 'nope',
            volume: 'g9z',
          ),
        ),
      );
      await _pumpAsync(tester, times: 30);
      expect(englishVolume.isDefault, isTrue);
      expect(find.textContaining('Making friends'), findsWidgets);
    });
  });

  group('学、练、闯', () {
    testWidgets('单元列表出假册的单元', (tester) async {
      SharedPreferences.setMockInitialValues({
        'english.firstExperience.done.v1': true,
      });
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(_useFakeVolume);
      await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
      await _pumpAsync(tester);
      expect(find.byType(UnitTile), findsOneWidget);
      expect(find.textContaining('Fake Zoo'), findsWidgets);
    });

    testWidgets('课列表按数据：2 课，没有第 3 课', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(_useFakeVolume);
      await tester.pumpWidget(
        const MaterialApp(
          home: LessonListPage(assetPath: 'assets/pep/g3b/data/unit1.json'),
        ),
      );
      await _pumpAsync(tester, times: 30);
      expect(find.byKey(const ValueKey<String>('lesson-1')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lesson-2')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('lesson-3')), findsNothing);
    });

    test('学：学习内容与题库（练）都读假册目录', () async {
      await _useFakeVolume();
      const path = 'assets/pep/g3b/data/unit1.json';
      final unit = await const UnitRepository().load(path);
      expect(lessonsOf(unit), hasLength(2));
      await loadLearnContent(unit.code);
      final banks = await const QuestionTypeBankRepository().load(path);
      expect(banks, isNotEmpty);
    });

    testWidgets('闯：假册没有的游戏数据（考场）给提示，不空白、不读缺省册', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(_useFakeVolume);
      await tester.pumpWidget(
        const MaterialApp(
          home: ExamHallPage(assetPath: 'assets/pep/g3b/data/unit1.json'),
        ),
      );
      await _pumpAsync(tester);
      expect(find.byType(LxEmptyState), findsOneWidget);
      expect(find.textContaining('还在整理中'), findsOneWidget);
    });

    testWidgets('本单元句型页：假册没有句型数据时给提示，不显示缺省册的句子', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.runAsync(_useFakeVolume);
      await tester.pumpWidget(
        const MaterialApp(
          home: UnitSentencesPage(
            unitCode: 'Unit 1',
            assetPath: 'assets/pep/g3b/data/unit1.json',
          ),
        ),
      );
      await _pumpAsync(tester);
      expect(find.byKey(const ValueKey<String>('sentence-0')), findsNothing);
      expect(find.byType(LxEmptyState), findsOneWidget);
    });
  });

  group('契约', () {
    test('缺省册的 catalog.json 与运行时 index.json 的单元一致', () async {
      final v = await ensureEnglishVolume();
      final ed = EnglishEditions.parse(
        await rootBundle.loadString(EnglishEditions.assetPath),
      );
      final entry = ed.published.singleWhere(
        (e) => e.edition == v.edition && e.volume == v.volume,
      );
      final cat = jsonDecode(
        await rootBundle.loadString('assets/${entry.catalog}'),
      ) as Map<String, dynamic>;
      final idx = await const UnitIndex().load();
      final cu = (cat['units'] as List).cast<Map<String, dynamic>>();
      expect(cu.map((u) => u['unitCode']), idx.map((u) => u.code));
      expect(cu.map((u) => u['title']), idx.map((u) => u.title));
    });

    test(
      '单元考：英语尚未接入单元考试运行，接入后（#8716 S-82-c）按册读取并补测',
      () {},
      skip: '依赖 S-82-c 单元考试接入；当前仅有考场缺数据提示的测试',
    );
  });

  group('进度分册', () {
    test('缺省册沿用旧键，旧进度照常可读', () async {
      SharedPreferences.setMockInitialValues({
        'english.unit1.progress': '{"learned":[1]}',
      });
      await ensureEnglishVolume();
      final store = const ProgressStore(unitCode: 'Unit 1');
      expect(store.key, 'english.unit1.progress');
      final p = await store.load();
      expect(p.hasLearned(1), isTrue);
    });

    test('假册进度另存，不碰缺省册同名单元；切回缺省册旧进度还在', () async {
      SharedPreferences.setMockInitialValues({
        'english.unit1.progress': '{"learned":[1]}',
      });
      await _useFakeVolume();
      const store = ProgressStore(unitCode: 'Unit 1');
      expect(store.key, 'english.pep.g3b.unit1.progress');
      expect((await store.load()).learned, isEmpty);
      await store.save(Progress()..markLearned(2));
      await ensureEnglishVolume();
      final back = await const ProgressStore(unitCode: 'Unit 1').load();
      expect(back.hasLearned(1), isTrue);
      expect(back.hasLearned(2), isFalse);
    });
  });
}
