import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/daily_task_card.dart';
import 'package:lelexue_hub/growth_page.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/scene_layout.dart';

class _Auth implements AuthClient {
  @override
  Future<AuthSession> refresh(String t) async =>
      throw const AuthException('invalid_session');
  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async => AuthSession(
    userId: UserId('u1'),
    kind: AuthKind.student,
    sessionToken: 't',
  );
  @override
  Future<void> logout(String t) async {}
}

class _Src implements MasterySummarySource {
  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String u) async => {
    SubjectCode.english: [
      MasteryRecord(
        knowledgePointId: 'e1',
        level: 3,
        achievedAt: DateTime.utc(2026, 12, 20),
      ),
      MasteryRecord(
        knowledgePointId: 'e2',
        level: 2,
        achievedAt: DateTime.utc(2026, 12, 21),
      ),
    ],
  };
}

Future<void> _pump(
  WidgetTester t,
  Size size, {
  MasterySummarySource? src,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final auth = AuthController(_Auth());
  await auth.login(type: 'x', loginName: 'x', password: 'x');
  await t.pumpWidget(
    MaterialApp(
      home: HubHomePage(
        auth: auth,
        growthSource: src,
        growthCatalog: const GrowthCatalog(
          names: {
            SubjectCode.english: {'e1': '问候', 'e2': '颜色'},
          },
          totalOnline: {SubjectCode.english: 4},
        ),
        taskController: DailyTaskController(
          modules: subjectRegistry,
          storage: InMemoryProgressStorage(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('宽屏：左横幅右成长卡同一行，五科卡 3+2', (t) async {
    await _pump(t, const Size(1300, 900));
    final banner = t.getRect(find.byType(SceneBanner));
    final growth = t.getRect(find.byType(GrowthCard));
    expect(banner.left, lessThan(growth.left));
    expect(banner.top, growth.top);
    expect(banner.height, growth.height); // 两栏等高
    final ys = [
      for (final e in find.byType(SubjectGradientCard).evaluate())
        t.getTopLeft(find.byWidget(e.widget)).dy,
    ];
    expect(ys.where((y) => y == ys.first).length, 3);
    expect(ys.where((y) => y == ys.last).length, 2);
    expect(find.byKey(const Key('growth-card-empty')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('窄屏：问候一行，横幅在成长卡之上，科目 2 列、最后一张整行', (t) async {
    await _pump(t, const Size(360, 640));
    final greet = t.getSize(find.byKey(const Key('hub-greeting')));
    expect(greet.height, lessThan(30)); // 一行
    expect(
      t.getTopLeft(find.byType(SceneBanner)).dy,
      lessThan(t.getTopLeft(find.byType(GrowthCard)).dy),
    );
    final cards = find.byType(SubjectGradientCard);
    expect(cards, findsNWidgets(5));
    expect(
      t.getSize(cards.last).width,
      greaterThan(t.getSize(cards.first).width * 1.8),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('成长卡用真实汇总：星星=各知识点星数和，已学课，已掌握=3 星', (t) async {
    await _pump(t, const Size(1300, 900), src: _Src());
    final card = t.widget<GrowthCard>(find.byType(GrowthCard));
    expect(card.stars, 5);
    expect(card.learnedLessons, 2);
    expect(card.masteredPoints, 1);
    expect(find.byKey(const Key('growth-card-empty')), findsNothing);
  });

  testWidgets('今天没有小任务时横幅仍有一个主按钮「选一科开始」', (t) async {
    await _pump(t, const Size(1300, 900));
    expect(find.byKey(const Key('home-pick-subject')), findsOneWidget);
  });
}
