import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/user_scope.dart';
import 'package:lelexue_english/entry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_english/domain/student_identity.dart';
import 'package:lelexue_english/ui/english_session.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:lelexue_english/ui/screen_time_scope.dart';
import 'package:shared/playtime/playtime.dart';
import 'package:shared/playtime/playtime_config_source.dart';

void main() {
  // 入口先让本地数据属于当前学生（读存储）；这里直接标成已就绪，测试不关心换学生。
  setUp(() => markEnglishUserScopedForTest('stu-001'));
  testWidgets('返回键调用 onExit，且不直接弹出路由', (tester) async {
    var exits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => buildSubjectEntry(
                  userId: UserId('stu-001'),
                  subject: SubjectCode.english,
                  onExit: () => exits++,
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(exits, 1);
  });

  testWidgets('入口把 hub 传入的 UserId 提供给子树', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
        ),
      ),
    );
    final ctx = tester.element(find.byType(EnglishSession));
    expect(EnglishSession.identityOf(ctx).userId, 'stu-001');
  });

  testWidgets('单元列表页读取 hub 身份：有则显示已登录标记，无则不显示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('已登录'), findsOneWidget);
    expect(find.text('stu-001'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    expect(find.bySemanticsLabel('已登录'), findsNothing);
  });

  testWidgets('没有会话时返回无身份，不伪造', (tester) async {
    late StudentIdentity id;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            id = EnglishSession.identityOf(c);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(id.userId, isNull);
  });

  test('HubStudentIdentity 拒绝空白 UserId', () {
    expect(() => HubStudentIdentity(' '), throwsArgumentError);
    expect(HubStudentIdentity('stu-9').userId, 'stu-9');
  });

  testWidgets('入口按下发配置启用时长提醒，来源为空时不假设数值（EN-T-093）', (tester) async {
    final src = _FakeSource(
      PlaytimeConfig(dailyLimitMinutes: 40, reminderLeadMinutes: 5),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('stu-001'),
          subject: SubjectCode.english,
          onExit: () {},
          playtimeConfigSource: src,
        ),
      ),
    );
    await tester.pump();
    expect(src.loaded.map((u) => u.value), ['stu-001']);
    final scope = tester.widget<ScreenTimeScope>(find.byType(ScreenTimeScope));
    final c = scope.configProvider!();
    expect(c.dailyLimit, const Duration(minutes: 40));
    expect(c.warnBefore, const Duration(minutes: 5));

    markEnglishUserScopedForTest('stu-002');
    final empty = _FakeSource(null);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: buildSubjectEntry(
          userId: UserId('stu-002'),
          subject: SubjectCode.english,
          onExit: () {},
          playtimeConfigSource: empty,
        ),
      ),
    );
    await tester.pump();
    final s2 = tester.widget<ScreenTimeScope>(find.byType(ScreenTimeScope));
    expect(s2.configProvider!().dailyLimit, isNull);
  });
}

class _FakeSource implements PlaytimeConfigSource {
  _FakeSource(this.config);
  final PlaytimeConfig? config;
  final List<UserId> loaded = [];

  @override
  Future<PlaytimeConfig?> load(UserId userId) async {
    loaded.add(userId);
    return config;
  }
}
