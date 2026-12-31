import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/growth_page.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:lelexue_hub/daily_task_card.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/progress/progress_store.dart';

class _Auth implements AuthClient {
  @override
  Future<AuthSession> refresh(String t) async =>
      throw const AuthException('invalid_session');
  @override
  Future<AuthSession> login(
          {required String type,
          required String loginName,
          required String password}) async =>
      AuthSession(
          userId: UserId('u1'), kind: AuthKind.student, sessionToken: 't');
  @override
  Future<void> logout(String t) async {}
}

class _Src implements MasterySummarySource {
  _Src(this.fn);
  final Future<Map<SubjectCode, List<MasteryRecord>>> Function() fn;
  @override
  Future<Map<SubjectCode, List<MasteryRecord>>> fetch(String u) => fn();
}

final _catalog = GrowthCatalog(
  names: {
    SubjectCode.english: {'e1': '问候', 'e2': '颜色'},
  },
  totalOnline: {SubjectCode.english: 4},
);

Future<void> _pump(WidgetTester t, MasterySummarySource src,
    {bool login = true, GrowthCatalog? catalog}) async {
  final auth = AuthController(_Auth());
  if (login) await auth.login(type: 'x', loginName: 'x', password: 'x');
  await t.pumpWidget(MaterialApp(
    home: HubHomePage(
      auth: auth,
      growthSource: src,
      growthCatalog: catalog ?? _catalog,
      taskController: DailyTaskController(
          modules: subjectRegistry, storage: InMemoryProgressStorage()),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('有进度时显示已学 N / M 课', (t) async {
    await _pump(
        t,
        _Src(() async => {
              SubjectCode.english: [
                MasteryRecord(
                    knowledgePointId: 'e1',
                    level: 2,
                    achievedAt: DateTime.utc(2026, 12, 20)),
                MasteryRecord(
                    knowledgePointId: 'e2',
                    level: 1,
                    achievedAt: DateTime.utc(2026, 12, 21)),
              ],
            }));
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
    expect(find.text('从这里开始'), findsWidgets);
  });

  testWidgets('读取失败时显示还没开始且首页正常', (t) async {
    await _pump(t, _Src(() async => throw Exception('boom')));
    expect(find.text('从这里开始'), findsWidgets);
    expect(find.textContaining('已完成'), findsNothing);
    expect(find.text('我的科目'), findsOneWidget);
  });

  testWidgets('未登录显示还没开始', (t) async {
    await _pump(t, _Src(() async => {}), login: false);
    expect(find.text('从这里开始'), findsWidgets);
    expect(find.textContaining('已完成'), findsNothing);
  });

  // S-81-m：服务端没有掌握记录（要达标才有），但学科本机已有作答，首页卡取较大值。
  testWidgets('服务端无记录时用学科本机已开始的知识点数（S-81-m）', (t) async {
    await _pump(
      t,
      _Src(() async => {}),
      catalog: GrowthCatalog(
        names: _catalog.names,
        totalOnline: _catalog.totalOnline,
        localStarted: {SubjectCode.english: (u) async => 3},
      ),
    );
    expect(find.text('已完成 3 / 4 课'), findsOneWidget);
  });

  testWidgets('服务端读取失败也能用本机已开始数；本机读取失败不影响（S-81-m）', (t) async {
    await _pump(
      t,
      _Src(() async => throw Exception('boom')),
      catalog: GrowthCatalog(
        names: _catalog.names,
        totalOnline: _catalog.totalOnline,
        localStarted: {
          SubjectCode.english: (u) async => 2,
          SubjectCode.math: (u) async => throw Exception('local boom'),
        },
      ),
    );
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
    expect(find.text('我的科目'), findsOneWidget);
  });

  testWidgets('本机数小于服务端数时仍以服务端为准（S-81-m）', (t) async {
    await _pump(
      t,
      _Src(() async => {
            SubjectCode.english: [
              MasteryRecord(
                  knowledgePointId: 'e1',
                  level: 2,
                  achievedAt: DateTime.utc(2026, 12, 20)),
              MasteryRecord(
                  knowledgePointId: 'e2',
                  level: 2,
                  achievedAt: DateTime.utc(2026, 12, 21)),
            ],
          }),
      catalog: GrowthCatalog(
        names: _catalog.names,
        totalOnline: _catalog.totalOnline,
        localStarted: {SubjectCode.english: (u) async => 1},
      ),
    );
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
  });

  // S-81-m：物理掌握事件的 id 在名称表内才计入已学；名称表缺失（读取超时）时降级为还没开始。
  MasteryRecord physRec(String id) => MasteryRecord(
      knowledgePointId: id,
      level: 1,
      achievedAt: DateTime.utc(2026, 12, 28));

  testWidgets('物理有掌握事件且 id 在名称表内时首页卡显示已学数（S-81-m）', (t) async {
    await _pump(
      t,
      _Src(() async => {
            SubjectCode.physics: [physRec('p1'), physRec('p2')],
          }),
      catalog: GrowthCatalog(
        names: {
          SubjectCode.physics: {'p1': '凸透镜', 'p2': '光的反射'},
        },
        totalOnline: {SubjectCode.physics: 4},
      ),
    );
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
  });

  testWidgets('物理名称表缺失或 id 不在表内时降级为还没开始，首页正常（S-81-m）', (t) async {
    await _pump(
      t,
      _Src(() async => {
            SubjectCode.physics: [physRec('k900')],
          }),
      catalog: GrowthCatalog(
        names: {
          SubjectCode.physics: {'p1': '凸透镜'},
        },
        totalOnline: {SubjectCode.physics: 4},
      ),
    );
    expect(find.textContaining('已完成'), findsNothing);
    expect(find.text('从这里开始'), findsWidgets);
    expect(find.text('我的科目'), findsOneWidget);
  });
}
