import 'back_helper.dart';

import 'package:lelexue_math/unit01/unit01_loader.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'lesson_nav.dart';

import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/rest_reminder.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// MA-11-b 脚本化试玩（非真人，决定 0069）。
// 从数学入口开始，按默认设置（入岛过场、概念动画、升级特效、第 2 岛解锁过场全部开启）
// 模拟五类学生走完第 1 单元 20 题，记录完成率、第 1 分钟反馈、成长节点与时长。
// 时长为虚拟时钟：每题思考 8 秒、读答错提示 5 秒，动画按实际时长播完或立即跳过。
// 记录见 apps/math/docs/unit01-playtest-record.md 第二节与 #191。

final _source = File('assets/pep/g3a/data/math-g3-unit01-items.json')
    .readAsStringSync();
// 答错后补做的是同点备用题（MA-205），不在首轮题文件里，一并查。
final _items = [
  ...parseUnit01Items(_source),
  ...parseUnit01Items(
    File('assets/pep/g3a/data/math-g3-unit01-variants.json').readAsStringSync(),
  ),
];

const _think = Duration(seconds: 8);
const _readHint = Duration(seconds: 5);

/// 一类模拟学生。
class Profile {
  const Profile(
    this.name, {
    required this.firstTryWrong,
    this.watch = true,
    this.tapFirst = false,
  });

  final String name;

  /// 第 n 题（0 起）第一次是否答错；答错后读提示再改对。
  final bool Function(int n) firstTryWrong;

  /// true：动画看完；false：一出现就跳过。
  final bool watch;

  /// true：不看题，总点界面上第一个选项，直到答对。
  final bool tapFirst;
}

class Report {
  Duration elapsed = Duration.zero;
  Duration? firstQuestion;
  Duration? firstFeedback;
  Duration? firstXp;
  final List<Duration> levelUps = [];
  Duration? island2Unlock;
  int questions = 0;
  int firstTryCorrect = 0;
  int hintsShown = 0;
  int animationsWatched = 0;
  int animationsSkipped = 0;
  String level = '';
  String summary = '';

  String fmt(Duration? d) => d == null ? '无' : '${d.inSeconds} 秒';

  void log(String name) => debugPrint(
    '[playtest] $name｜完成 $questions/20｜首次答对 $firstTryCorrect/20｜'
    '首题 ${fmt(firstQuestion)}｜首次反馈 ${fmt(firstFeedback)}｜'
    '首次经验 ${fmt(firstXp)}｜升级 ${levelUps.map(fmt).join('、')}｜'
    '第 2 岛解锁 ${fmt(island2Unlock)}｜总时长 ${fmt(elapsed)}｜'
    '提示 $hintsShown 次｜动画看完 $animationsWatched、跳过 $animationsSkipped｜$level｜$summary',
  );
}

class Player {
  Player(this.tester, this.profile);

  final WidgetTester tester;
  final Profile profile;
  final Report r = Report();

  Future<void> wait(Duration d) async {
    await tester.pump(d);
    r.elapsed += d;
  }

  bool has(String key) => find.byKey(Key(key)).evaluate().isNotEmpty;

  void noteXp() {
    if (r.firstXp == null && has('xp-gain-text')) r.firstXp = r.elapsed;
  }

  /// 播完或跳过一段带 [skipKey] 的动画；返回 false 表示它已在退场、无需处理。
  Future<bool> animation(String skipKey) async {
    if (!profile.watch) {
      // 等转场结束、学生看清按钮再点（约 1 秒）。
      await wait(const Duration(seconds: 1));
      // 上一段刚跳过、正在退场的页面不再计数。
      if (!has(skipKey)) return false;
      await tester.tap(find.byKey(Key(skipKey)));
      await wait(const Duration(milliseconds: 500));
      r.animationsSkipped++;
      return true;
    }
    var guard = 0;
    while (has(skipKey) && guard++ < 70) {
      await wait(const Duration(seconds: 1));
      noteXp();
    }
    expect(has(skipKey), isFalse, reason: '$skipKey 应在 70 秒内自然结束');
    await wait(const Duration(milliseconds: 500));
    r.animationsWatched++;
    return true;
  }

  /// 处理叠在页面上的升级特效与第 2 岛解锁过场。
  Future<void> overlays() async {
    for (var i = 0; i < 4; i++) {
      if (has('levelup-skip')) {
        final at = r.elapsed;
        if (await animation('levelup-skip')) r.levelUps.add(at);
      } else if (has('island2-unlock-skip')) {
        final at = r.elapsed;
        if (await animation('island2-unlock-skip')) r.island2Unlock ??= at;
      } else {
        return;
      }
    }
  }

  Future<void> tapOption(String option) async {
    await tester.tap(find.byKey(Key('option-$option')));
    await tester.pump();
    noteXp();
    await wait(const Duration(milliseconds: 400));
    noteXp();
  }

  Future<void> question() async {
    // 等转场结束再读题。
    await tester.pumpAndSettle();
    final n = r.questions;
    r.firstQuestion ??= r.elapsed;
    final prompt = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
    final item = _items.firstWhere((e) => e.prompt == prompt);
    await wait(_think);
    final order = displayOptions(item);
    var choices = profile.tapFirst
        ? order
        : [if (profile.firstTryWrong(n)) item.distractors.first, item.answer];
    var first = true;
    for (final c in choices) {
      await tapOption(c);
      r.firstFeedback ??= r.elapsed;
      expect(has('feedback'), isTrue);
      if (judgeChoice(item, c)) {
        if (first) r.firstTryCorrect++;
        break;
      }
      first = false;
      r.hintsShown++;
      final fb = tester
          .widget<Text>(find.descendant(
              of: find.byKey(const Key('feedback')),
              matching: find.textContaining(item.hint ?? '别着急，换个角度再看一次。')))
          .data!;
      expect(fb, contains(item.hint ?? '别着急，换个角度再看一次。'));
      await wait(_readHint);
    }
    await overlays();
    await tapNext(tester);
    await wait(const Duration(milliseconds: 500));
    r.questions++;
  }

  Future<Report> play({ProgressStorage? storage}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('playtest-${profile.name}'),
          onExit: () {},
          storage: storage,
          loadUnit01Source: () async => _source,
        ),
      ),
    );
    await wait(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('math-unit01')));
    await wait(const Duration(milliseconds: 500));
    // MA-43-c：第 1 单元分 3 课；每课做完（出现 summary）回课列表，再进下一课。
    var lesson = 0; // 已完成的课数
    for (var guard = 0; guard < 400; guard++) {
      await overlays();
      if (has('summary')) {
        r.summary = tester.widget<Text>(find.byKey(const Key('summary'))).data!;
        lesson++;
        await goBack(tester); // 步骤页
        await tester.pumpAndSettle();
        await goBack(tester); // 课列表
        await tester.pumpAndSettle();
        if (lesson == 3) break;
      }
      if (has('island1-intro-skip')) {
        await animation('island1-intro-skip');
      } else if (has('concept-skip')) {
        await animation('concept-skip');
      } else if (has('prompt')) {
        await question();
      } else if (has('lesson-step-observe')) {
        await tapVisible(tester, find.byKey(const Key('lesson-step-observe')));
        await wait(const Duration(milliseconds: 500));
      } else if (has('math-lesson-1-${lesson + 1}')) {
        await tapVisible(tester, find.byKey(Key('math-lesson-1-${lesson + 1}')));
        await wait(const Duration(milliseconds: 500));
      } else {
        await wait(const Duration(milliseconds: 500));
      }
    }
    await goBack(tester);
    await tester.pumpAndSettle();
    r.level = tester.widget<Text>(find.byKey(const Key('math-level'))).data!;
    r.log(profile.name);
    return r;
  }
}

final _careful = Profile('A 认真型（全看动画、全对）', firstTryWrong: (_) => false);
final _typical = Profile('B 典型型（每点错 1 题）', firstTryWrong: (n) => n % 5 == 1);
final _struggling = Profile(
  'C 吃力型（每点错 2 题）',
  firstTryWrong: (n) => n % 5 == 1 || n % 5 == 3,
);
final _skipper = Profile(
  'D 跳过型（动画全跳过、全对）',
  firstTryWrong: (_) => false,
  watch: false,
);
final _guesser = Profile(
  'E 乱点型（总点第一个）',
  firstTryWrong: (_) => false,
  watch: false,
  tapFirst: true,
);

void main() {
  mathAutoAdvanceDelay = null; // 测试手动点「下一题」（MA-46-b）
  mathGroupSize = null; // 测试一次做完全部题（MA-46-b 分组）
  testWidgets('A 认真型：20 题走完，第 1 分钟有反馈，10 题升 2 级并解锁第 2 岛，20 题满经验', (
    tester,
  ) async {
    final r = await Player(tester, _careful).play();
    expect(r.questions, 20);
    expect(r.firstFeedback! < const Duration(minutes: 1), isTrue);
    expect(r.levelUps.length, 1);
    expect(r.island2Unlock, isNotNull);
    expect(r.level, '等级 2｜经验 40');
    expect(r.elapsed < restReminderAfter, isTrue, reason: '整单元一次走完不超过 20 分钟');
    expect(find.textContaining('第二单元 混合运算'), findsOneWidget);
  });

  testWidgets('B 典型型：每点 4/5 正确率 80%，仍全部掌握到 2 级', (tester) async {
    final r = await Player(tester, _typical).play();
    expect(r.questions, 20);
    expect(r.hintsShown, 4);
    expect(r.levelUps.length, 1);
    expect(r.level, '等级 2｜经验 40');
  });

  testWidgets('C 吃力型：每点 3/5 正确率 60%，能走完但没有经验与升级（发现）', (tester) async {
    final r = await Player(tester, _struggling).play();
    expect(r.questions, 20);
    expect(r.hintsShown, 8);
    expect(r.firstXp, isNull);
    expect(r.levelUps, isEmpty);
    expect(r.level, '等级 1｜经验 0');
  });

  testWidgets('D 跳过型：所有动画可跳过，成长节点不丢', (tester) async {
    final r = await Player(tester, _skipper).play();
    expect(r.questions, 20);
    expect(r.animationsWatched, 0);
    expect(r.levelUps.length, 1);
    expect(r.island2Unlock, isNotNull);
    expect(r.level, '等级 2｜经验 40');
  });

  testWidgets('E 乱点型：总点第一个选项不能全对，不能刷出掌握', (tester) async {
    final r = await Player(tester, _guesser).play();
    expect(r.questions, 20);
    expect(r.firstTryCorrect, lessThan(20), reason: '答案位置已打散');
    expect(r.levelUps.length, lessThan(1));
  });

  testWidgets('跨会话：走完后重进入口，等级与第 2 岛保持', (tester) async {
    final storage = InMemoryProgressStorage();
    await Player(tester, _skipper).play(storage: storage);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('playtest-${_skipper.name}'),
          onExit: () {},
          storage: storage,
          loadUnit01Source: () async => _source,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('等级 2｜经验 40'), findsOneWidget);
    expect(find.textContaining('第二单元 混合运算'), findsOneWidget);
  });

  testWidgets('休息提示（0043）：作答 20 分钟出现，可关闭，再满 20 分钟再次出现', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('playtest-rest'),
          onExit: () {},
          loadUnit01Source: () async => _source,
          playIsland1Intro: false,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();
    await enterLessonStep(tester, 1, 1);
    for (
      var i = 0;
      i < 10 && find.byType(RestReminderBanner).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(RestReminderBanner), findsOneWidget);
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await tester.pump(const Duration(minutes: 19));
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await tester.pump(const Duration(minutes: 1));
    expect(find.byKey(const Key('rest-reminder')), findsOneWidget);
    expect(find.text(restReminderText), findsOneWidget);
    await tester.tap(find.byKey(const Key('rest-dismiss')));
    await tester.pump();
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await tester.pump(const Duration(minutes: 20));
    expect(find.byKey(const Key('rest-reminder')), findsOneWidget);
  });

  test('答案位置打散：20 题中答案在每个位置都出现', () {
    final counts = <int, int>{};
    for (final item in _items) {
      final p = displayOptions(item).indexOf(item.answer);
      counts[p] = (counts[p] ?? 0) + 1;
      expect(displayOptions(item), displayOptions(item), reason: '同题顺序稳定');
      expect(displayOptions(item).toSet(), item.options.toSet());
    }
    debugPrint('[playtest] 答案位置分布 $counts');
    expect(counts.keys.toSet(), {0, 1, 2});
    // MA-93：换共通洗牌件后，20 题小样本分布随种子变；大样本占比见 choice_position_share_test。
    expect(counts.values.every((c) => c >= 2 && c <= 12), isTrue);
  });
}
