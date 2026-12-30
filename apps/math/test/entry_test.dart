import 'back_helper.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:lelexue_math/unit01/practice_layout.dart' show PracticeOption;
import 'package:shared/widgets/widgets.dart' show ChoiceTile;
import 'package:shared_preferences/shared_preferences.dart';

import 'lesson_nav.dart';

// 与 hub 打包的资源同一文件，确保 k004、k006 能经入口进入。
final _source = File('assets/pep/g3a/data/math-g3-unit01-items.json')
    .readAsStringSync();

Widget _host({required VoidCallback onExit}) => MaterialApp(
  home: MathEntry(
    userId: UserId('dev-test'),
    onExit: onExit,
    loadUnit01Source: () async => _source,
    playIsland1Intro: false,
    unlockAllLessons: true,
  ),
);

void main() {
  mathAutoAdvanceDelay = null; // 测试手动点「下一题」（MA-46-b）
  mathGroupSize = null; // 测试一次做完全部题（MA-46-b 分组）
  testWidgets('buildSubjectEntry 返回数学入口', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('dev-test'),
          subject: SubjectCode.math,
          onExit: () {},
        ),
      ),
    );
    expect(find.text('乐乐学·数学'), findsOneWidget);
    expect(find.byKey(const Key('math-unit01')), findsOneWidget);
  });

  testWidgets('点返回时调用 onExit', (tester) async {
    var exited = 0;
    await tester.pumpWidget(_host(onExit: () => exited++));
    await tester.tap(find.byKey(const Key('math-exit')));
    expect(exited, 1);
  });

  testWidgets('从入口按课依次走到 k004–k006 并完成单元（MA-43-c）', (tester) async {
    await tester.pumpWidget(_host(onExit: () {}));
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();

    final prompts = <String>[];
    // 第 1 单元 3 课：5、10、5 题（MA-69 移出 k002、k005 后）；做完一课回课列表再进下一课。
    for (final (lesson, count) in [(1, 5), (2, 10), (3, 5)]) {
      await enterLessonStep(tester, 1, lesson);
      // 答错的题会放到本组末尾再来一次（MA-46-b），所以按「是否出现小结」循环。
      var guard = 0;
      while (find.byKey(const Key('summary')).evaluate().isEmpty &&
          guard++ < count * 2) {
        final prompt = tester.widget<Text>(find.byKey(const Key('prompt')));
        prompts.add(prompt.data!);
        final option = find.byWidgetPredicate(
          (w) => (w is ChoiceTile || w is PracticeOption) && w.key.toString().contains('option-'),
        );
        await tester.tap(option.first);
        await tester.pump();
        // 升级题，升级页播完（或被跳过）再继续。
        await tester.pumpAndSettle();
        await tapNext(tester);
        // 下一题前可能先播概念动画，等其播完再继续。
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('summary')), findsOneWidget);
      await goBack(tester);
      await tester.pumpAndSettle();
      await goBack(tester);
      await tester.pumpAndSettle();
    }
    final items = parseUnit01Items(_source);
    final p2 = items.where((e) => RegExp(r'k00[4-6]$').hasMatch(e.id));
    expect(p2.length, 10);
    for (final item in p2) {
      expect(prompts, contains(item.prompt));
    }
    // 20 道首轮题；答错的题补做的是同点备用题（MA-205），所以不同题干只会多不会少。
    expect(prompts.toSet().length, greaterThanOrEqualTo(20));
  });

  testWidgets('hub 入口按包路径读取第 1 单元资源（#191 修正）', (tester) async {
    // 入口启动时就会读各单元题目数据（算「完成」要看 1★），前面的用例已把它缓存进 rootBundle；
    // 这里清掉缓存，才能看到本用例真正发出的请求。
    rootBundle.evict(unit01PackageAssetPath);
    rootBundle.evict(unit01AssetPath);
    final requested = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          requested.add(utf8.decode(message!.buffer.asUint8List()));
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('dev-test'),
          subject: SubjectCode.math,
          onExit: () {},
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('math-unit01')));
    // 入岛过场（可跳过）结束后进入课列表，课列表读取题目数据；逐秒推进直到请求出现。
    for (
      var i = 0;
      i < 40 && !requested.contains(unit01PackageAssetPath);
      i++
    ) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(unit01PackageAssetPath, startsWith('packages/lelexue_math/'));
    expect(requested, contains(unit01PackageAssetPath));
    expect(requested, isNot(contains(unit01AssetPath)));
  });

  testWidgets('入口启动时按 UserId 恢复已存的经验与等级（MA-12-a）', (tester) async {
    final storage = InMemoryProgressStorage();
    final user = UserId('dev-test');
    await MathProgressRepository(
      storage,
      userId: user,
    ).save(const MathProgress(xp: 120, awarded: {'k001|1'}).toLedger());
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(userId: user, storage: storage, onExit: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('等级 5｜经验 120'), findsOneWidget);
  });

  testWidgets('换一个 UserId 不读到他人进度（MA-12-a）', (tester) async {
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('a'),
    ).save(const MathProgress(xp: 120).toLedger());
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(userId: UserId('b'), storage: storage, onExit: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('等级 1｜经验 0'), findsOneWidget);
  });

  testWidgets('buildSubjectEntry 使用 hub 注入的持久化存储，重启后进度仍在（MA-40-c）', (
    tester,
  ) async {
    final user = UserId('dev-test');
    SharedPreferences.setMockInitialValues({});
    addTearDown(ProgressStorageHolder.resetForTest);
    // 第一次运行：hub 注入持久化存储并写入进度。
    ProgressStorageHolder.install(await PersistentProgressStorage.open());
    await MathProgressRepository(
      ProgressStorageHolder.current,
      userId: user,
    ).save(const MathProgress(xp: 120, awarded: {'k001|1'}).toLedger());
    // 模拟重启：丢弃旧存储对象，重新打开同一份落盘数据。
    ProgressStorageHolder.resetForTest();
    ProgressStorageHolder.install(await PersistentProgressStorage.open());
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: user,
          subject: SubjectCode.math,
          onExit: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('等级 5｜经验 120'), findsOneWidget);
  });
}
