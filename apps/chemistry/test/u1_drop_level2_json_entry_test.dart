import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/chemistry.dart';
import 'package:lelexue_chemistry/content/chemistry_unit1_drop_level2_content.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'support/unlocked_storage.dart';

// C1-05-e：下落选择 2★ 题目 JSON 的接入测试（资源注册、加载、入口进入页面）。
final Map<String, ProgressStorage> _storage = {};

void main() {
  setUp(() async {
    _storage['test-user'] = await unlockedStorage(UserId('test-user'));
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('2★ 数据文件可由资源包加载并与文件解析一致', () async {
    final fromBundle = await loadU1DropLevel2(rootBundle);
    final fromFile = parseU1DropLevel2(
      File(u1DropLevel2AssetPath).readAsStringSync(),
    );
    expect(fromBundle.map((q) => q.id), fromFile.map((q) => q.id));
    expect(fromBundle, isNotEmpty);
  });

  test('2★ 数据文件元信息：level=2、k001、game=drop，每题含必填字段', () {
    final root = jsonDecode(
      File(u1DropLevel2AssetPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(root['game'], 'drop');
    expect(root['level'], 2);
    expect(root['knowledgePointId'], 'chemistry.g9.v1.u01.k001');
    for (final q in (root['questions'] as List).cast<Map<String, dynamic>>()) {
      for (final k in ['id', 'prompt', 'answer', 'explanation']) {
        expect(q[k], isA<String>(), reason: '${q['id']} 缺 $k');
        expect((q[k] as String).trim(), isNotEmpty);
      }
    }
  });

  testWidgets('入口点击 2★ 下落选择按钮，加载 JSON 并显示第一题', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('test-user'),
          storage: _storage['test-user'],
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    const label = 'U1 下落选择 应用 物理变化与化学变化（2★）';
    await findInEntry(tester, find.text(label));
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

    final first = parseU1DropLevel2(
      File(u1DropLevel2AssetPath).readAsStringSync(),
    ).first;
    expect(find.text(first.prompt), findsOneWidget);
    expect(find.byKey(const Key('bin-chemical')), findsOneWidget);
    expect(find.byKey(const Key('bin-physical')), findsOneWidget);
  });
}
