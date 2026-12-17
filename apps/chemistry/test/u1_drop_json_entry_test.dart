import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart'
    show ByteData, CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

class _NoLearnBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw FlutterError('missing $key');
}

// C1-04-d：下落选择 1★ 题目 JSON 的接入测试（资源注册、加载、入口进入页面）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pubspec 已登记 assets/rj/g9a/data/，数据文件可由资源包加载并解析', () async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/rj/g9a/data/'));
    final fromBundle = await loadU1Drop(rootBundle);
    final fromFile = parseU1DropQuestions(
      File(u1DropAssetPath).readAsStringSync(),
    );
    expect(fromBundle.map((q) => q.id), fromFile.map((q) => q.id));
    expect(fromBundle, isNotEmpty);
  });

  test('数据文件元信息：1★、k001、game=drop，每题含 id/prompt/answer/explanation', () {
    final root = jsonDecode(
      File(u1DropAssetPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(root['game'], 'drop');
    expect(root['level'], 1);
    expect(root['knowledgePointId'], 'chemistry.g9.v1.u01.k001');
    for (final q in (root['questions'] as List).cast<Map<String, dynamic>>()) {
      for (final k in ['id', 'prompt', 'answer', 'explanation']) {
        expect(q[k], isA<String>(), reason: '${q['id']} 缺 $k');
        expect((q[k] as String).trim(), isNotEmpty);
      }
    }
  });

  testWidgets('入口点击下落选择按钮，加载 JSON 并显示第一题', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-user'),
          subject: SubjectCode.chemistry,
          // 本用例测下落选择入口，不含先学后练：学习数据读不到时不设学习门。
          learnBundle: _NoLearnBundle(),
          onExit: () {},
        ),
      ),
    );
    // 第一单元按钮在资源加载完成后才出现，需真实异步读取资源。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    const label = '认识 1★ · 下落选择 物理变化与化学变化';
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('intro-start')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    final first = parseU1DropQuestions(File(u1DropAssetPath).readAsStringSync())
        .first;
    expect(find.text(first.prompt), findsOneWidget);
    expect(find.byKey(const Key('bin-chemical')), findsOneWidget);
    expect(find.byKey(const Key('bin-physical')), findsOneWidget);
  });
}
