import 'support/spell_test_helper.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/acceptance_bank.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/first_outpost_page.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 英语第一单元脚本化试玩（非真人，决定 0069；学科自评依据，0053 第 2 条）。
// 从独立入口 LelexueEnglishApp 开始，按默认设置模拟几类学生：
// 首次启动（开场动画 → 首个据点）→ 单元列表 → Unit 1 地图 → 按顺序挑战全部关卡 → 单元验收入口。
// 时长为虚拟估算：每题思考 6 秒，答错后读讲解 4 秒，动画按「立即跳过」计。
// 记录见 docs/product/english-unit1-selfassessment.md。

/// PEP 三上第 1 单元全部关卡题目（用于按显示内容找回题目）。
final _unitQuestions = [
  for (final l
      in const UnitLoader()
          .parse(File('assets/data/pep/unit1.json').readAsStringSync())
          .levels)
    ...l.questions,
];

const _think = 6;
const _readHint = 4;

class Profile {
  const Profile(
    this.name, {
    required this.firstTryWrong,
    this.tapInOrder = false,
  });

  final String name;

  /// 第 n 题（全程累计，0 起）第一次是否故意答错；答错后读讲解再改对。
  final bool Function(int n) firstTryWrong;

  /// true：不看题，从第一个选项起依次点，直到答对。
  final bool tapInOrder;
}

class Report {
  int seconds = 0;
  int questions = 0;
  int firstTryCorrect = 0;
  int? firstFeedbackAt;
  final Map<String, String> results = {};
  String acceptance = '';

  String line(String name) =>
      '[playtest] $name｜作答 $questions 题｜首次答对 $firstTryCorrect｜'
      '首次反馈 ${firstFeedbackAt ?? '-'} 秒｜估算用时 ${(seconds / 60).toStringAsFixed(1)} 分钟｜'
      '${results.entries.map((e) => '${e.key}:${e.value}').join('、')}｜验收入口：$acceptance';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  setUpAll(() {
    // 音频插件在测试环境没有实现，模拟掉（同 prototype_v2_test）。
    for (final ch in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(ch, (message) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  // 资源缓存的 Future 属于上一个用例的假时钟，不清掉会让下一个用例永远等不到加载完成。
  setUp(rootBundle.clear);

  /// 资源与本地存储为异步读取：反复让出真实时间并刷新，直到 [f] 出现。
  Future<void> waitFor(WidgetTester tester, Finder f) async {
    for (var i = 0; i < 60 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const LelexueEnglishApp());
    await waitFor(tester, find.text('Unit 1 Making friends'));
  }

  /// 当前关卡首次答错的题（按答错顺序），组末「再来一次」时按此顺序出现。
  final missedInOrder = <Question>[];

  Future<void> openUnit1(WidgetTester tester) async {
    await openApp(tester);
    await tester.ensureVisible(find.text('Unit 1 Making friends'));
    await tester.pump();
    await tester.tap(find.text('Unit 1 Making friends'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await waitFor(tester, find.text('认词关 1'));
    await tester.pumpAndSettle();
  }

  /// 在当前关卡页答一题。
  Future<void> answer(WidgetTester tester, Profile p, Report r) async {
    final page = tester.widget<LevelPage>(find.byType(LevelPage));
    final counter = tester
        .widget<Text>(find.byKey(const ValueKey('question-counter')))
        .data!;
    final Question q;
    if (counter.startsWith('再来一次')) {
      // 组末再来一次（EN-T-244）：按首次答错的顺序找回原题。
      q =
          missedInOrder[int.parse(
                RegExp(r'\d+').firstMatch(counter)!.group(0)!,
              ) -
              1];
    } else {
      final idx = int.parse(RegExp(r'\d+').firstMatch(counter)!.group(0)!) - 1;
      // Boss、复习关的抽题由应用决定，按屏幕上实际显示的题面在本单元全部题目中找到对应题。
      // 题面可能是图片或不是纯文字，所以以选项全部在屏幕上为准，题面在屏幕上的优先。
      final shown = _unitQuestions
          .where(
            (c) => c.options.every((o) => find.text(o).evaluate().isNotEmpty),
          )
          .toList();
      q = shown.firstWhere(
        (c) => find.text(c.prompt).evaluate().isNotEmpty,
        orElse: () => shown.isEmpty ? page.level.questions[idx] : shown.first,
      );
    }
    r.seconds += _think;
    final n = r.questions++;
    // 屏幕上的选项顺序可能与数据里不同：按正确选项的文字找到它所在的位置。
    var answerIdx = q.answer;
    for (var i = 0; i < q.options.length; i++) {
      if (find
          .descendant(
            of: find.byKey(ValueKey('option-$i')),
            matching: find.text(q.options[q.answer]),
          )
          .evaluate()
          .isNotEmpty) {
        answerIdx = i;
      }
    }
    final order = p.tapInOrder
        ? [for (var i = 0; i < q.options.length; i++) i]
        : [
            if (p.firstTryWrong(n)) (answerIdx + 1) % q.options.length,
            answerIdx,
          ];
    var first = true;
    for (final i in order) {
      if (spellPadShown()) {
        // 看图拼词：非正确项 = 点一张错牌；正确项 = 拼出整个词。
        if (i != answerIdx) {
          await spellTapWrong(tester, q.options[q.answer]);
        } else {
          await spellWord(tester, q.options[q.answer]);
        }
      } else {
        final opt = find.byKey(ValueKey('option-$i'));
        await tester.ensureVisible(opt);
        await tester.tap(opt);
      }
      await tester.pump(const Duration(milliseconds: 300));
      r.firstFeedbackAt ??= r.seconds;
      final ok = find.byKey(const ValueKey('next')).evaluate().isNotEmpty;
      if (first && ok) r.firstTryCorrect++;
      if (first && !ok && !counter.startsWith('再来一次')) missedInOrder.add(q);
      first = false;
      if (ok) break;
      r.seconds += _readHint;
    }
    final next = find.byKey(const ValueKey('next'));
    expect(next, findsOneWidget, reason: '${page.level.id} ${q.id} 应能答对进入下一题');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// 打开地图上的关卡 [title]，答完全部题目，返回结算文字。未解锁时返回「未解锁」。
  Future<String> playLevel(
    WidgetTester tester,
    String title,
    Profile p,
    Report r,
  ) async {
    final tile = find.text(title);
    if (tile.evaluate().isEmpty) return '不在地图上';
    missedInOrder.clear();
    await tester.ensureVisible(tile.first);
    await tester.pumpAndSettle();
    await tester.tap(tile.first);
    await tester.pumpAndSettle();
    await waitFor(tester, find.byType(LevelPage));
    if (find.byType(LevelPage).evaluate().isEmpty) return '未解锁';
    var guard = 0;
    while (find.text('返回地图').evaluate().isEmpty && guard++ < 60) {
      await answer(tester, p, r);
    }
    await tester.pumpAndSettle();
    final passed = find.text('过关！').evaluate().isNotEmpty;
    final rate = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((s) => s.startsWith('一次答对'), orElse: () => '');
    await tester.ensureVisible(find.text('返回地图'));
    await tester.tap(find.text('返回地图'));
    await tester.pumpAndSettle();
    await waitFor(tester, find.text('认词关 1'));
    return '${passed ? '通过' : '未通过'}（${rate.replaceAll('一次答对 ', '')}）';
  }

  String acceptanceLabel(WidgetTester tester) {
    final f = find.byKey(const ValueKey<String>('acceptance-entry'));
    if (f.evaluate().isEmpty) return '无';
    final texts = tester
        .widgetList<Text>(find.descendant(of: f, matching: find.byType(Text)))
        .map((t) => t.data ?? '');
    return texts.join();
  }

  // 关卡标题取自 PEP 单元数据（认词关数量随词数而定）；数据里没有的关卡在地图上不存在，playLevel 会跳过。
  final levels = [
    for (final l
        in const UnitLoader()
            .parse(File('assets/data/pep/unit1.json').readAsStringSync())
            .levels)
      if (l.stage != Stage.boss) l.title,
    '单元 Boss',
    '复习关',
  ];

  final retry = Profile('再挑战', firstTryWrong: (n) => n % 5 == 4);
  final perfect = Profile('全对', firstTryWrong: (_) => false);

  final profiles = [
    Profile('全对', firstTryWrong: (_) => false),
    Profile('一般（每 4 题错 1）', firstTryWrong: (n) => n % 4 == 3),
    Profile('吃力（每 2 题错 1）', firstTryWrong: (n) => n.isOdd),
    Profile('乱点（按顺序点到对）', firstTryWrong: (_) => false, tapInOrder: true),
  ];

  for (final p in profiles) {
    testWidgets('模拟学生「${p.name}」走完第 1 单元地图', (tester) async {
      SharedPreferences.setMockInitialValues({
        'english.firstExperience.done.v1': true,
      });
      await openUnit1(tester);
      final r = Report();
      for (final title in levels) {
        var result = await playLevel(tester, title, p, r);
        // 未通过时再挑战一次：看过讲解后，按「一般」学生的正确率作答（真实学生最常见的做法）。
        if (result.startsWith('未通过') && title != '单元 Boss') {
          result = '$result→${await playLevel(tester, title, retry, r)}';
        }
        // Boss 未通过：先做补救关（通过线 100%，最多 3 次，第 3 次按全对计），再挑战 Boss 一次。
        if (result.startsWith('未通过') && title == '单元 Boss') {
          final tries = <String>[];
          for (var k = 0; k < 3; k++) {
            final t = await playLevel(
              tester,
              '补救关',
              k < 2 ? retry : perfect,
              r,
            );
            tries.add(t);
            if (t.startsWith('通过')) break;
          }
          r.results['补救关'] = tries.join('→');
          result = '$result→${await playLevel(tester, title, retry, r)}';
        }
        if (result != '不在地图上') r.results[title] = result;
      }
      r.acceptance = acceptanceLabel(tester);
      debugPrint(r.line(p.name));
      expect(
        r.results['认词关 1']!.split('→').last,
        startsWith('通过'),
        reason: '首关应可通过（含一次再挑战）',
      );
    });
  }

  testWidgets('全对学生：单元验收入口解锁 → 通过验收 → 第 2 单元可进入', (tester) async {
    // 学科页顶部多了 v2 横幅，窗口加高才能一次建出 6 张单元卡来数锁。
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    final all = [
      for (final l in unit.levels) ...l.questions,
      ...parseAcceptanceBank(
        File('assets/data/pep/question_bank/unit1_choose.json')
            .readAsStringSync(),
      ),
    ];
    // PEP 三上的关卡目前只有认词题与复习题，不带知识点编码，2★ 知识点无法靠闯关获得；
    // 句型、运用题随 EN-T-282 题库接入地图后再改为闯关获得。这里先按「知识点已达 2★」预置进度。
    await const ProgressStore(unitCode: 'Unit 1').save(
      Progress(mastered: [for (final k in unit.knowledgePoints) '${k.id}#2']),
    );
    await openUnit1(tester);
    final p = Profile('全对', firstTryWrong: (_) => false);
    final r = Report();
    for (final title in levels) {
      await playLevel(tester, title, p, r);
    }
    final trace = <String>['第 1 轮后：${acceptanceLabel(tester)}'];
    var round = 1;
    while (acceptanceLabel(tester) != '单元验收' && round < 8) {
      round++;
      await playLevel(tester, '运用关', p, r);
      trace.add('运用关第 $round 次后：${acceptanceLabel(tester)}');
    }
    debugPrint('[playtest] 验收入口｜${trace.join('｜')}');
    expect(acceptanceLabel(tester), '单元验收', reason: '全对学生应能解锁单元验收');

    // 收集页（EN-T-214）：打完关后图鉴已点亮、技能卡已获得。
    await tester.tap(find.byKey(const ValueKey<String>('unit-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('unit-menu-collection')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('collection-album')),
      findsOneWidget,
    );
    expect(find.textContaining('已点亮 0/'), findsNothing, reason: '打完关后图鉴应有点亮');
    await tester.tap(find.text('技能卡'));
    await tester.pumpAndSettle();
    expect(find.text('已获得'), findsWidgets, reason: '2★ 的知识点应获得技能卡');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 做单元验收（每题选正确答案）。
    final entry = find.byKey(const ValueKey<String>('acceptance-entry'));
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await waitFor(
      tester,
      find.byKey(const ValueKey<String>('acceptance-start')),
    );
    expect(
      find.byKey(const ValueKey<String>('acceptance-start')),
      findsOneWidget,
      reason: '验收卷应能生成（题库抽题，中事 A2）',
    );
    await tester.tap(find.byKey(const ValueKey<String>('acceptance-start')));
    await tester.pumpAndSettle();
    var answered = 0;
    final paperIds = <String>[];
    while (find
            .byKey(const ValueKey<String>('acceptance-next'))
            .evaluate()
            .isNotEmpty &&
        answered < 40) {
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toSet();
      final q = all.firstWhere(
        (q) => texts.contains(q.prompt) && q.options.every(texts.contains),
      );
      final opt = find.byKey(ValueKey<String>('acceptance-option-${q.answer}'));
      await tester.ensureVisible(opt.first);
      await tester.tap(opt.first);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('acceptance-next')));
      await tester.pumpAndSettle();
      paperIds.add(q.id);
      answered++;
    }
    await waitFor(tester, find.text('通过验收！'));
    expect(find.text('通过验收！'), findsOneWidget);
    await tester.ensureVisible(find.text('返回地图'));
    await tester.tap(find.text('返回地图'));
    await tester.pumpAndSettle();

    // 回到单元列表（地图 → 课列表 → 单元列表），看第 2 单元是否解锁。
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await waitFor(tester, find.textContaining('Unit 2'));
    final lockText = find.byIcon(Icons.lock_rounded); // v2 单元卡用小锁表示未解锁
    for (var i = 0; i < 30 && lockText.evaluate().length > 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    // 6 个单元：通过第 1 单元验收后，只有第 3～6 单元仍显示锁定。
    final sameSession = lockText.evaluate().length == 4;
    // 重新打开应用再看一次。
    await tester.pumpWidget(const SizedBox());
    await openApp(tester);
    await waitFor(tester, find.textContaining('Unit 2'));
    for (var i = 0; i < 30 && lockText.evaluate().length != 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final afterRestart = lockText.evaluate().length == 4;
    debugPrint(
      '[playtest] 验收｜作答 $answered 题（题库 ${paperIds.where((id) => id.contains('.ch')).length} 题），通过｜第 2 单元解锁：同一会话 ${sameSession ? '是' : '否'}、重开应用后 ${afterRestart ? '是' : '否'}',
    );
    expect(sameSession, isTrue, reason: '通过验收回到单元列表，第 2 单元应当场解锁');
    expect(afterRestart, isTrue, reason: '通过第 1 单元验收后第 2 单元应解锁');
    await tester.tap(find.text('Unit 2 Different families'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await waitFor(tester, find.text('认词关 1'));
    expect(find.text('完成上一单元的单元验收（90% 通过）后解锁本单元。'), findsNothing);
  });

  testWidgets('首次启动：开场可跳过，首个据点第 1 分钟内给出反馈并回到单元列表', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const LelexueEnglishApp());
    final skip = find.byKey(const Key('story-skip-all'));
    // 首次启动要先读本地标记与首个据点题库（异步），再推出开场动画。
    await waitFor(tester, skip);
    var seconds = 0;
    expect(skip, findsOneWidget, reason: '首次启动应先播开场动画，且可跳过');
    seconds += 2;
    // 等页面转场结束、学生看清按钮再点。
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(skip);
    await tester.pumpAndSettle();
    // 跳过后若停在断点页或「故事看完啦！」页，学生再点一次按钮进入首个据点。
    var extraTaps = 0;
    for (final f in [
      find.byKey(const Key('story-break-practice')),
      find.widgetWithText(TextButton, '返回'),
      find.widgetWithText(FilledButton, '返回'),
      find.text('返回'),
    ]) {
      if (find.byType(FirstOutpostPage).evaluate().isNotEmpty) break;
      if (f.evaluate().isEmpty) continue;
      seconds += 2;
      extraTaps++;
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }
    await waitFor(tester, find.byType(FirstOutpostPage));
    debugPrint('[playtest] 首次启动｜跳过开场后另点 $extraTaps 次进入首个据点');
    expect(
      find.byType(FirstOutpostPage),
      findsOneWidget,
      reason: '跳过开场后进入首个据点',
    );
    var taps = 0;
    for (
      var i = 0;
      i < 4 && find.byKey(const Key('fo-lit')).evaluate().isEmpty;
      i++
    ) {
      seconds += _think;
      taps++;
      await tester.tap(find.byKey(Key('fo-option-$i')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle(const Duration(seconds: 1));
    debugPrint('[playtest] 首次启动｜点击 $taps 次点亮首个据点｜估算 $seconds 秒');
    expect(seconds, lessThanOrEqualTo(60));
    // 点亮后不再自动弹入门小测：直接回到单元列表，顶部有可选的「先测一测」小卡；
    // 点开小测可随时停下，停下后看报告，返回即回到单元列表。
    expect(find.byKey(const Key('diagnostic-stop')), findsNothing);
    expect(find.byKey(const ValueKey('diagnostic-card')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('diagnostic-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagnostic-stop')), findsOneWidget);
    await tester.tap(find.byKey(const Key('diagnostic-stop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-where')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(
      find.text('Unit 1 Making friends'),
      findsOneWidget,
      reason: '完成后回到单元列表',
    );
  });
}
