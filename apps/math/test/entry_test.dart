import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 与 hub 打包的资源同一文件，确保 k004–k006 能经入口进入。
final _source = File('assets/data/math-g3-unit01-items.json').readAsStringSync();

Widget _host({required VoidCallback onExit}) => MaterialApp(
      home: MathEntry(
        userId: UserId('dev-test'),
        onExit: onExit,
        loadUnit01Source: () async => _source,
        playIsland1Intro: false,
      ),
    );

void main() {
  testWidgets('buildSubjectEntry 返回数学入口', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('dev-test'),
        subject: SubjectCode.math,
        onExit: () {},
      ),
    ));
    expect(find.text('乐乐学·数学'), findsOneWidget);
    expect(find.byKey(const Key('math-unit01')), findsOneWidget);
  });

  testWidgets('点返回时调用 onExit', (tester) async {
    var exited = 0;
    await tester.pumpWidget(_host(onExit: () => exited++));
    await tester.tap(find.byKey(const Key('math-exit')));
    expect(exited, 1);
  });

  testWidgets('从入口可依次走到 k004–k006 并完成单元', (tester) async {
    await tester.pumpWidget(_host(onExit: () {}));
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();

    final prompts = <String>[];
    for (var i = 0; i < 30; i++) {
      final prompt = tester.widget<Text>(find.byKey(const Key('prompt')));
      prompts.add(prompt.data!);
      final option = find.byWidgetPredicate(
        (w) => w is ElevatedButton && w.key.toString().contains('option-'),
      );
      await tester.tap(option.first);
      await tester.pump();
      // MA-07-e：第 15、30 题会升级，升级页播完（或被跳过）再继续。
      await tester.pumpAndSettle();
      await tester.tap(find.text('下一题'));
      // MA-04-i：下一题前可能先播概念动画，等其播完再继续。
      await tester.pumpAndSettle();
    }
    final items = parseUnit01Items(_source);
    final p2 = items.where((e) => RegExp(r'k00[4-6]$').hasMatch(e.id));
    expect(p2.length, 15);
    for (final item in p2) {
      expect(prompts, contains(item.prompt));
    }
    expect(find.text('这一单元你学会了从不同位置观察，下一站再见！'), findsOneWidget);
  });

  testWidgets('hub 入口按包路径读取第 1 单元资源（#191 修正）', (tester) async {
    final requested = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
      requested.add(utf8.decode(message!.buffer.asUint8List()));
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null));

    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('dev-test'),
        subject: SubjectCode.math,
        onExit: () {},
      ),
    ));
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();

    expect(unit01PackageAssetPath, startsWith('packages/lelexue_math/'));
    expect(requested, contains(unit01PackageAssetPath));
    expect(requested, isNot(contains(unit01AssetPath)));
  });

  testWidgets('入口启动时按 UserId 恢复已存的经验与等级（MA-12-a）', (tester) async {
    final storage = InMemoryProgressStorage();
    final user = UserId('dev-test');
    await MathProgressRepository(storage, userId: user).save(
      const MathProgress(xp: 120, awarded: {'k001|1'}).toLedger(),
    );
    await tester.pumpWidget(MaterialApp(
      home: MathEntry(userId: user, storage: storage, onExit: () {}),
    ));
    await tester.pumpAndSettle();
    expect(find.text('等级 5｜经验 120'), findsOneWidget);
  });

  testWidgets('换一个 UserId 不读到他人进度（MA-12-a）', (tester) async {
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(storage, userId: UserId('a'))
        .save(const MathProgress(xp: 120).toLedger());
    await tester.pumpWidget(MaterialApp(
      home: MathEntry(userId: UserId('b'), storage: storage, onExit: () {}),
    ));
    await tester.pumpAndSettle();
    expect(find.text('等级 1｜经验 0'), findsOneWidget);
  });

  testWidgets('MA-40-c：入口使用共通持有者注入的存储（hub 启动时注入持久化实现）', (tester) async {
    final injected = InMemoryProgressStorage();
    ProgressStorageHolder.install(injected);
    addTearDown(ProgressStorageHolder.resetForTest);
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('dev-ma40c'),
        subject: SubjectCode.math,
        onExit: () {},
      ),
    ));
    final entry = tester.widget<MathEntry>(find.byType(MathEntry));
    expect(identical(entry.storage, injected), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('buildSubjectEntry 使用 hub 注入的持久化存储，重启后进度仍在（MA-40-c）', (tester) async {
    final user = UserId('dev-test');
    SharedPreferences.setMockInitialValues({});
    addTearDown(ProgressStorageHolder.resetForTest);
    // 第一次运行：hub 注入持久化存储并写入进度。
    ProgressStorageHolder.install(await PersistentProgressStorage.open());
    await MathProgressRepository(ProgressStorageHolder.current, userId: user)
        .save(const MathProgress(xp: 120, awarded: {'k001|1'}).toLedger());
    // 模拟重启：丢弃旧存储对象，重新打开同一份落盘数据。
    ProgressStorageHolder.resetForTest();
    ProgressStorageHolder.install(await PersistentProgressStorage.open());
    await tester.pumpWidget(MaterialApp(
      home: buildSubjectEntry(
        userId: user,
        subject: SubjectCode.math,
        onExit: () {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('等级 5｜经验 120'), findsOneWidget);
  });
}
