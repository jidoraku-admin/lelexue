import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/asset_paths.dart';
import 'package:lelexue_chinese/data/chinese_editions.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'volume_paths.dart';

// 换册自动测试（决定 0082、S-54-a；核查 docs/planning/volume-swap-audit-2026-12-30）：
// 假册只存在于 test/fixtures，不进 pubspec、不进产品。
const _fx = 'test/fixtures/fake_volume/assets';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<ChineseEditions> _fakeEditions() async =>
    ChineseEditions.parse(File('$_fx/editions.json').readAsStringSync());

Future<TextbookToc> _fakeToc() async =>
    TextbookToc.fromJson(_json('$_fx/fakeed/g4b/toc.json'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('editions.json 与契约', () {
    final real = ChineseEditions.parse(
      File('assets/editions.json').readAsStringSync(),
    );

    test('缺省册取自 editions.json，且是已发布的册', () {
      expect(real.defaultEdition, defaultChineseEdition);
      expect(real.defaultVolume, defaultChineseVolume);
      expect(real.isPublished(real.defaultEdition, real.defaultVolume), isTrue);
    });

    test('catalog.json 与 toc.json 的单元、课一致', () {
      final cat = _json('$testVolumeDir/catalog.json');
      final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
      expect(cat['edition'], defaultChineseEdition);
      expect(cat['volume'], defaultChineseVolume);
      final units = (cat['units'] as List).cast<Map<String, dynamic>>();
      expect(units.length, toc.unitCount);
      for (var i = 0; i < units.length; i++) {
        final u = toc.units[i];
        expect(units[i]['code'], 'u${u.no.toString().padLeft(2, '0')}');
        final ls = (units[i]['lessons'] as List).cast<Map<String, dynamic>>();
        expect(
          [for (final l in ls) l['title']],
          [for (final l in u.lessons) l.title],
        );
      }
    });

    test('版本册解析：已发布的采用，草稿、未知回落默认册', () {
      final fake = ChineseEditions.parse(
        File('$_fx/editions.json').readAsStringSync(),
      );
      expect(fake.resolve('fakeed', 'g4b'), ('fakeed', 'g4b'));
      expect(fake.resolve('fakeed', 'g4a'), ('tongbian', 'g3a')); // 草稿
      expect(fake.resolve('nope', 'g1a'), ('tongbian', 'g3a')); // 未知
      expect(fake.resolve(null, null), ('tongbian', 'g3a'));
    });
  });

  test('册内数据文件名不带册码也能读到，旧的带册码名仍兼容', () {
    expect(
      chineseVolumeFileKeys('spot-items', edition: 'fakeed', volume: 'g4b'),
      [
        'packages/lelexue_chinese/assets/fakeed/g4b/chinese-spot-items.json',
        'assets/fakeed/g4b/chinese-spot-items.json',
        'packages/lelexue_chinese/assets/fakeed/g4b/chinese-g4b-spot-items.json',
        'assets/fakeed/g4b/chinese-g4b-spot-items.json',
      ],
    );
    // 缺省册文件已是统一名：第一个键就读得到，不再先 404 再回退。
    expect(File('$testVolumeDir/chinese-spot-items.json').existsSync(), isTrue);
  });

  test('单元数取目录：园地题按给定的单元读，不再固定 1–8', () async {
    // 假册第 9 单元不存在也不抛错（缺文件跳过）。
    final groups = await loadGardenItems(
      _DirBundle(_fx),
      edition: 'fakeed',
      volume: 'g4b',
      units: const [1, 9, 12],
    );
    expect(groups, isEmpty);
    expect(chineseUnitLabel(12), '第十二单元');
    expect(chineseUnitLabel(20), '第二十单元');
    expect(chineseUnitLabel(25), '第二十五单元');
  });

  group('选册 → 学 → 练', () {
    Future<void> pumpEntry(
      WidgetTester tester, {
      String? edition,
      String? volume,
      required ProgressStorage storage,
    }) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('s-vol'),
            subject: SubjectCode.chinese,
            onExit: () {},
            edition: edition,
            volume: volume,
            editionsLoader: _fakeEditions,
            tocLoader: _fakeToc,
            loader: () async => ChineseUnitData.fromJson(
              _json('$_fx/fakeed/g4b/chinese-unit1.json'),
            ),
            wordChainLoader: () async => const [],
            storage: storage,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('hub 选了假册：入口进的是假册，看得到假册课名，能进字音配对', (tester) async {
      await pumpEntry(
        tester,
        edition: 'fakeed',
        volume: 'g4b',
        storage: InMemoryProgressStorage(),
      );
      final e = tester.widget<ChineseEntry>(find.byType(ChineseEntry));
      expect((e.edition, e.volume), ('fakeed', 'g4b'));
      expect(find.textContaining('四年级下册（试验）'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('lesson-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('试验课一'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('step-match')));
      await tester.pumpAndSettle();
      expect(find.text('乐乐学·语文'), findsNothing); // 已进玩法页
    });

    testWidgets('选到草稿册或不认识的册：回落默认册，不白屏', (tester) async {
      await pumpEntry(
        tester,
        edition: 'fakeed',
        volume: 'g4a',
        storage: InMemoryProgressStorage(),
      );
      final e = tester.widget<ChineseEntry>(find.byType(ChineseEntry));
      expect(
        (e.edition, e.volume),
        (defaultChineseEdition, defaultChineseVolume),
      );
    });
  });

  group('进度分册', () {
    test('假册答题不动缺省册进度；缺省册旧键仍可读，假册不吃旧键', () async {
      final storage = InMemoryProgressStorage();
      final uid = UserId('s-prog');
      final def = ChineseProgressRepository(storage, userId: uid);
      final fake = ChineseProgressRepository(
        storage,
        userId: uid,
        edition: 'fakeed',
        volume: 'g4b',
      );
      // 升级前写下的旧键（不带版本册）：只算缺省册。
      await storage.write(
        ProgressKey(
          subject: SubjectCode.chinese,
          userId: uid,
          scope: 'unit1.progress',
        ),
        const ChineseProgress(completedSteps: {'match'}).toJson(),
      );
      expect((await def.load(1)).completedSteps, {'match'});
      expect((await fake.load(1)).completedSteps, isEmpty);

      await fake.completeStep(1, 'radical');
      expect((await fake.load(1)).completedSteps, {'radical'});
      expect((await def.load(1)).completedSteps, {'match'});
    });
  });

  test('第二册考试：考试数据待共通接入（#8716 S-82-c）后按册读取', () {
    // 现状：assets/exam 有数据文件，语文代码无读取者；接入后在此改成真实断言。
  }, skip: '依赖 #8716（单元考接入）');
}

/// 只认一个目录里的文件的资源包假体（键不存在时抛 FlutterError）。
class _DirBundle extends CachingAssetBundle {
  _DirBundle(this.root);
  final String root;

  @override
  Future<ByteData> load(String key) => throw UnimplementedError(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final rel = key.replaceFirst('packages/lelexue_chinese/', '');
    final f = File('$root/${rel.replaceFirst('assets/', '')}');
    if (!f.existsSync()) throw FlutterError('Unable to load asset: $key');
    return f.readAsStringSync();
  }
}
