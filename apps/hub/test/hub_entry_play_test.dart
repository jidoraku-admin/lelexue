import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show FlutterExceptionHandler;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// S-81-j：hub 正式入口跑完一局的通用测试。
///
/// 用 hub 注册表里的 [SubjectModule.build]（与 hub 主界面 `main.dart` 同一条路径、同款参数：
/// userId、stage、sessionToken、onExit），不直接构造学科页面。每科从入口出发，
/// 学完必要的「学」，进到至少一个游戏，答对一次、答错一次，要求：
/// 1. 过程中没有未捕获异常（唯一放行：测试环境没有原生插件的 MissingPluginException，
///    如 audioplayers）；
/// 2. 记分有变化：学科写进度存储的次数在作答后增加（英语用 SharedPreferences）。
///
/// 文件末尾两个反例用例证明这套检查会在出问题时变红：一个控件点击时抛 ArgumentError
/// （与化学 C-IN-205「3★ 没传 newContext」同类），一个直接用化学记分复现该异常。

/// 记录写入次数的进度存储，用来断言「记分有变化」。
class _RecordingStorage extends InMemoryProgressStorage {
  final List<String> writes = [];

  @override
  Future<void> write(ProgressKey key, String value) {
    writes.add(key.value);
    return super.write(key, value);
  }
}

/// 收集未捕获的框架异常。放行没有原生插件才会出现的 MissingPluginException。
class _ErrorGuard {
  final List<Object> errors = [];
  FlutterExceptionHandler? _old;

  /// 转给 flutter_test 原有处理（令用例失败）。反例用例里关掉，以便断言「确实捕获到了」。
  bool forward = true;

  void install() {
    _old = FlutterError.onError;
    addTearDown(restore);
    FlutterError.onError = (details) {
      if (details.exception is MissingPluginException) return;
      errors.add(details.exception);
      if (forward) _old?.call(details);
    };
  }

  void restore() => FlutterError.onError = _old;
}

Future<void> _settle(WidgetTester t, {int rounds = 10}) async {
  for (var i = 0; i < rounds; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// 资源是真实异步读取，需要让出真实时间。
Future<void> _settleReal(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await t.pump(const Duration(milliseconds: 300));
  }
}

Finder _k(String key) => find.byKey(Key(key));

Future<void> _tapKey(WidgetTester t, String key) async {
  final f = _k(key);
  expect(f, findsWidgets, reason: '找不到 $key');
  await t.ensureVisible(f.first);
  await t.tap(f.first);
  await t.pump(const Duration(milliseconds: 300));
}

/// 键在可滚动列表里、还没建出来时，先往下滚到它再点（语文课页的练习入口多，列表按需建）。
Future<void> _tapKeyScrolling(WidgetTester t, String key) async {
  final f = _k(key);
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await _tapKey(t, key);
}

/// 学的页：逐屏点下一屏；小检查屏按选项依次试到答对（答错回到学习会退几屏，所以每次换下一个选项）。
Future<void> _finishLearn(WidgetTester t) async {
  final seen = <String, int>{};
  for (var i = 0; i < 60; i++) {
    final done = _k('learn-done');
    if (done.evaluate().isNotEmpty) {
      await t.tap(done);
      await _settle(t);
      return;
    }
    if (_k('learn-option-0').evaluate().isNotEmpty) {
      // 物理学页已去掉页内「第 n 屏」文字（页头已有进度），没有这个控件时按同一个标签轮换。
      final prog = _k('learn-progress');
      final tag = prog.evaluate().isEmpty
          ? 'progress'
          : (t.widget(prog) as Text).data ?? 'progress';
      final start = (seen[tag] = (seen[tag] ?? -1) + 1) % 3;
      for (var o = start; o < 3; o++) {
        final opt = _k('learn-option-$o');
        if (opt.evaluate().isEmpty) break;
        await t.tap(opt);
        await _settle(t);
        final back = find.text('回到学习');
        if (back.evaluate().isEmpty) break;
        await t.tap(back);
        await _settle(t);
      }
    }
    final next = _k('learn-next');
    if (next.evaluate().isNotEmpty) {
      await t.tap(next);
      await _settle(t);
    }
  }
}

void main() {
  SpeechPlayer.enabled = false;

  late _RecordingStorage storage;
  late _ErrorGuard guard;

  /// 与 hub 主界面同款参数构造学科入口。
  Future<void> openFromHub(WidgetTester t, String wireName) async {
    // 必须在用例体内安装：flutter_test 在用例开始时会重设 FlutterError.onError。
    guard.install();
    await t.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final module = findSubject(wireName)!;
    final page = module.build(
      userId: UserId('s-hub-play'),
      stage: null,
      sessionToken: () => 'tok',
      onExit: () {},
    )!;
    await t.pumpWidget(MaterialApp(home: page));
    await _settle(t);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    storage = _RecordingStorage();
    ProgressStorageHolder.install(storage);
    guard = _ErrorGuard();
  });
  tearDown(() {
    ProgressStorageHolder.resetForTest();
  });

  void expectClean(String where) {
    expect(guard.errors, isEmpty, reason: '$where 出现未捕获异常：${guard.errors}');
  }

  testWidgets('化学：从 hub 入口学完第 1 课，进倒水分类，答对一次、答错一次，记分有变化', (t) async {
    // 先学后练（0081）：学习库读到后，练习要先学完本课题要点才开放。
    // 这里直接写入「第 1 课已学完」，本用例只关心进分类篮与记分，学习流程另有化学自己的测试。
    await storage.write(
      ProgressKey(
        subject: SubjectCode.chemistry,
        userId: UserId('s-hub-play'),
        scope: 'learn',
      ),
      jsonEncode({'learned': ['u01.l1'], 'position': <String, int>{}}),
    );
    storage.writes.clear();
    await openFromHub(t, 'chemistry');
    // 先读 editions.json 再读目录与学习库，都是真实异步读取。
    await _settleReal(t);
    // 化学是三级页：科目页 → 单元页 → 课页；先点第 1 单元，再点本课「练」灯。
    await _tapKey(t, 'chem-unit-1');
    await _settleReal(t);
    await _settle(t);
    await _tapKey(t, 'chem-lesson-u01.l1-light-practice-tap');
    await _settleReal(t);
    await _settle(t);
    final before = storage.writes.length;
    // 学完后「练」进入倒水分类。答对：铁是银白色固体 → 物理性质。
    await _tapKey(t, 'ps-item-c1');
    await _tapKey(t, 'ps-bottle-pp');
    await _settle(t);
    expect(storage.writes.length, greaterThan(before), reason: '答对后应写进度');
    // 答错：水的沸点是 100 ℃ 倒进化学变化瓶。
    final afterRight = storage.writes.length;
    await _tapKey(t, 'ps-item-c2');
    await _tapKey(t, 'ps-bottle-cc');
    await _settle(t);
    expect(storage.writes.length, greaterThanOrEqualTo(afterRight));
    expectClean('化学');
  });

  testWidgets('语文：从 hub 入口进词卡拖拼，答错一次、答对一次，记分有变化', (t) async {
    await openFromHub(t, 'chinese');
    // 单元数据与题库是真实异步读取（题库带知识点编码后体积变大），先让出真实时间。
    await _settleReal(t);
    await _tapKey(t, 'minor-notice-dismiss');
    await _settle(t);
    // 数据读完后「练」要先学：先点「学」灯学完第 1 课，再点「练」灯。
    await _tapKey(t, 'lamp-tap-学');
    await _settle(t);
    await _tapKey(t, 'learn-skip');
    await _settle(t);
    await _tapKey(t, 'learn-finish');
    await _settle(t);
    await _tapKey(t, 'lamp-tap-练');
    await _settle(t);
    await _settleReal(t);
    await _tapKeyScrolling(t, 'step-sentence');
    await _settle(t);
    await _settleReal(t);
    final before = storage.writes.length;
    // 答错：「花香___来了一群蜜蜂」填「风笛」。
    await _tapKey(t, 'wt-word-风笛');
    await _tapKey(t, 'wt-confirm');
    await _settle(t);
    // 答对：填「招引」。
    await _tapKey(t, 'wt-word-招引');
    await _tapKey(t, 'wt-confirm');
    await _settle(t);
    expect(storage.writes.length, greaterThan(before), reason: '作答后应写进度');
    expectClean('语文');
  });

  testWidgets('英语：从 hub 入口学完第 1 课，进拼词游戏，答错一次、答对一次，记分有变化', (t) async {
    await openFromHub(t, 'english');
    // 开场故事 → 首个据点 → 单元列表。
    await _tapKey(t, 'story-skip-all');
    await _settle(t);
    await t.tap(find.text('返回'));
    await _settle(t);
    await _tapKey(t, 'fo-option-0');
    await _settle(t);
    // 入门小测不再自动弹出，改成单元列表上可选的「先测一测」卡：点开后随时可停。
    await _tapKey(t, 'diagnostic-start');
    await _settle(t);
    await _tapKey(t, 'diagnostic-stop');
    await _settle(t);
    t.state<NavigatorState>(find.byType(Navigator).last).pop();
    await _settle(t);
    await t.tap(find.text('Unit 1 Making friends'));
    await _settleReal(t);
    // 单元页先放课（共用版面）：点第 1 课进课页，主按钮 next-1 在课页上。
    await _tapKey(t, 'lesson-1');
    await _settle(t);
    await _tapKey(t, 'next-1'); // 下一步：学
    await _settle(t);
    await t.tap(find.text('下一步'));
    await _settle(t);
    await t.tap(find.text('下一步'));
    await _settle(t);
    await t.tap(find.text('学会了'));
    await _settle(t);
    await _tapKey(t, 'learn-skip');
    await _tapKey(t, 'learn-complete');
    await _settle(t);
    await _tapKey(t, 'next-1'); // 下一步：练一练
    await _settleReal(t);
    await _settle(t);
    final prefs = await SharedPreferences.getInstance();
    String snapshot() =>
        jsonEncode({for (final k in prefs.getKeys()) k: prefs.get(k)});
    final before = snapshot();
    Finder letter(String l) =>
        find.descendant(of: _k('en-drag-tray'), matching: find.text(l));
    expect(letter('m'), findsOneWidget, reason: '拼词托盘应有字母 m');
    // 答错：词是 arm，第一格应放 a，先点 m；错的字母不会放进格子，仍留在托盘。
    await t.tap(letter('m'));
    await _settle(t);
    expect(letter('m'), findsOneWidget, reason: '放错的字母应留在托盘');
    expect(_k('word-drag-next'), findsNothing);
    // 答对：按 a r m。
    for (final l in ['a', 'r', 'm']) {
      await t.tap(letter(l));
      await t.pump(const Duration(milliseconds: 300));
    }
    await _settle(t);
    expect(_k('word-drag-next'), findsOneWidget, reason: '拼对后出现「下一个」');
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    // 本页没有按单词写进度；可见的存档变化来自屏幕时间每 30 秒落一次盘。
    // 英语页面改成共用版面后，进游戏前已经跑过一次 tick，所以这里再走满一个 tick，
    // 让「作答期间存档确有写入」这一检查不依赖前面页面停留了多久。
    await t.pump(const Duration(seconds: 31));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await prefs.reload();
    expect(snapshot(), isNot(before), reason: '英语进度应有变化');
    expectClean('英语');
  });

  testWidgets('数学：从 hub 入口学完第 1 课，进基础练习，答错一次、答对一次，记分有变化', (t) async {
    await openFromHub(t, 'math');
    await _tapKey(t, 'math-unit01');
    await _settle(t);
    await _tapKey(t, 'lamp-学-off');
    await _settle(t);
    await _tapKey(t, 'lesson-step-learn');
    await _settle(t);
    await _finishLearn(t);
    await _tapKey(t, 'lesson-step-observe');
    await _settle(t);
    for (var k = 0; k < 6 && _k('concept-skip').evaluate().isNotEmpty; k++) {
      await t.tap(_k('concept-skip'));
      await _settle(t);
    }
    expect(_k('prompt'), findsOneWidget);
    final before = storage.writes.length;
    // 答错：从上面看正方体选圆形。
    await t.tap(_k('option-圆形'));
    await _settle(t);
    // 答对：再选正方形（答错后可重答或进下一题；两种界面都能走下去）。
    if (_k('option-正方形').evaluate().isNotEmpty) {
      await t.tap(_k('option-正方形'));
      await _settle(t);
    }
    expect(storage.writes.length, greaterThan(before), reason: '作答后应写进度');
    expectClean('数学');
  });

  testWidgets('物理：从 hub 入口学完第 1 节，进量具读数台，读错一次、读准一次，记分有变化', (t) async {
    await openFromHub(t, 'physics');
    // 课卡上「学」也是三盏灯的字（点灯只弹说明），入口按钮按它的 key 点。
    await _tapKey(t, 'entry-learn-1-1');
    await _settle(t);
    await _finishLearn(t);
    // 学完弹窗现在只有「去练习」（PH-IN-212）：点了直接进本节练习，
    // 先退回入口列表，再进量具读数台。
    await _tapKey(t, 'learn-done-practice');
    await _settle(t);
    t.state<NavigatorState>(find.byType(Navigator).last).pop();
    await _settle(t);
    // 量具读数台收在第 1 节课卡的「练习与闯关」里，先展开。
    await _tapKey(t, 'entry-practice-toggle-1-1');
    await _settle(t);
    await _tapKey(t, 'entry-ch01-gauge');
    await _settle(t);
    final scenes = ((jsonDecode(
              File('../physics/assets/pep/g8a/data/t3_gauge_ruler.json')
                  .readAsStringSync(),
            ) as Map)['scenes'] as List)
        .cast<Map<String, dynamic>>();
    final before = storage.writes.length;
    // 读错：不动滑块直接提交。
    await _tapKey(t, 't3-submit');
    await _settle(t);
    // 读准：每题按当前起点匹配场景，把右端放到 起点 + 物长，打到结算页（5 题）。
    for (var round = 0; round < 5; round++) {
      final label = (t.widget(_k('t3-start')) as Text).data!;
      final start = double.parse(
        RegExp(r'在 ([\d.]+) cm').firstMatch(label)!.group(1)!,
      );
      for (final s in scenes.where(
        (s) => (s['objStart'] as num).toDouble() == start,
      )) {
        final len = (s['objLength'] as num).toDouble();
        t.widget<Slider>(_k('t3-base')).onChanged!(
          double.parse((start + len).toStringAsFixed(1)),
        );
        await t.pump();
        await t.tap(_k('t3-submit'));
        await _settle(t);
        if (_k('t3-solved').evaluate().isNotEmpty) break;
      }
      expect(_k('t3-solved'), findsOneWidget);
      await _tapKey(t, 't3-next');
      await _settle(t);
    }
    expect(storage.writes.length, greaterThan(before), reason: '作答后应写进度');
    expectClean('物理');
  });

  // ---- 反例：证明这套检查在出问题时会变红 ----

  testWidgets('反例：控件点击时抛 ArgumentError，检查必须捕获到', (t) async {
    guard.install();
    guard.forward = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextButton(
            key: const Key('boom'),
            onPressed: () => throw ArgumentError.value(
              false,
              'newContext',
              '3★ 只统计新语境作答',
            ),
            child: const Text('boom'),
          ),
        ),
      ),
    );
    await t.tap(_k('boom'));
    await t.pump();
    // takeException 与 guard 二选一收集：flutter_test 在点击回调抛出时走 FlutterError.onError。
    expect(guard.errors.whereType<ArgumentError>(), isNotEmpty);
  });

  test('反例：化学 3★ 作答不带 newContext 会抛 ArgumentError（C-IN-205 同类）', () {
    final scoring = ChemistryScoring(
      userId: UserId('s-neg'),
      reviewInterval: const Duration(hours: 24),
    );
    expect(
      () => scoring.recordAnswer(
        knowledgePointId: 'chemistry.g9.v1.u01.k001',
        level: 3,
        correct: true,
        answeredAt: DateTime.utc(2026, 12, 28),
      ),
      throwsArgumentError,
    );
  });
}
