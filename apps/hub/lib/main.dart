import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/persistent_progress_storage.dart';
import 'package:shared/widgets/ui_kit.dart';

import 'package:shared/daily_task/daily_task.dart';
import 'package:shared/growth/growth_summary.dart';

import 'auth.dart';
import 'daily_task_card.dart';
import 'growth_page.dart';
import 'identity.dart';
import 'login_widgets.dart';
import 'registry.dart';

/// 身份服务地址，构建时用 `--dart-define=IDENTITY_BASE_URL=...` 覆盖。
const _identityBaseUrl =
    String.fromEnvironment('IDENTITY_BASE_URL', defaultValue: '/api/identity');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // S-47-a：注入持久化进度存储，学科入口经 ProgressStorageHolder.current 读取，重启不清空。
  await installPersistentProgressStorage();
  runApp(HubApp(
    auth: AuthController(HttpAuthClient(baseUrl: _identityBaseUrl)),
  ));
}

class HubApp extends StatelessWidget {
  const HubApp({
    super.key,
    required this.auth,
    this.growthSource,
    this.growthCatalog = const GrowthCatalog(),
  });

  final AuthController auth;

  /// 成长一页的数据源；null 时用数据平台 HTTP 源（S-51-b）。
  final MasterySummarySource? growthSource;
  final GrowthCatalog growthCatalog;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '乐乐学',
      theme: UiTokens.theme(),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';
        if (name == '/') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => HubHomePage(auth: auth),
          );
        }
        if (name == '/growth') {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => GrowthPage(
              auth: auth,
              catalog: growthCatalog,
              source: growthSource ??
                  HttpMasterySummarySource(
                    baseUrl: dataPlatformBaseUrl,
                    tokenProvider: () => auth.session?.sessionToken,
                  ),
            ),
          );
        }
        final match = RegExp(r'^/subjects/([a-z]+)$').firstMatch(name);
        if (match != null) {
          final module = findSubject(match.group(1)!);
          if (module != null) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) =>
                  SubjectEntryPage(module: module, auth: auth),
            );
          }
        }
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const Scaffold(body: Center(child: Text('页面不存在'))),
        );
      },
    );
  }
}

/// 入口页：登录状态条 + 今日任务卡 + 五张学科卡片（契约第 1 节、daily-task.md）。
class HubHomePage extends StatefulWidget {
  const HubHomePage({super.key, required this.auth, this.taskController});

  final AuthController auth;

  /// 测试可注入；默认用注册表与本机进度存储。
  final DailyTaskController? taskController;

  @override
  State<HubHomePage> createState() => _HubHomePageState();
}

class _HubHomePageState extends State<HubHomePage> {
  late final DailyTaskController _tasks = widget.taskController ??
      DailyTaskController(
        modules: subjectRegistry,
        storage: ProgressStorageHolder.current,
      );

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_refreshTasks);
    _refreshTasks();
  }

  @override
  void dispose() {
    widget.auth.removeListener(_refreshTasks);
    if (widget.taskController == null) _tasks.dispose();
    super.dispose();
  }

  void _refreshTasks() {
    _tasks.refresh(widget.auth.userId ?? currentDevUserId(), widget.auth.stage);
  }

  void _startTask(DailyTaskOffer offer) {
    final module = findSubject(offer.subject.wireName);
    final userId = widget.auth.userId ?? currentDevUserId();
    if (module == null || userId == null) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (ctx) =>
          module.build(
            userId: userId,
            stage: widget.auth.stage,
            onExit: () => Navigator.of(ctx).popUntil((r) => r.isFirst),
            initialTaskKey: offer.taskKey,
            onTaskGroupDone: _tasks.onGroupDone,
          ) ??
          Scaffold(
            appBar: AppBar(title: Text(module.displayName)),
            body: Center(child: Text('${module.displayName}：入口待接入')),
          ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('乐乐学'),
        actions: [
          IconButton(
            tooltip: '我的成长',
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () => Navigator.of(context).pushNamed('/growth'),
          ),
        ],
      ),
      body: Column(
        children: [
          LoginStatusBar(auth: widget.auth),
          DailyTaskCard(
            controller: _tasks,
            onLogin: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  SubjectLoginPage(auth: widget.auth, subjectName: '乐乐学'),
            )),
            onStart: _startTask,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = UiTokens.gridColumns(constraints.maxWidth);
                return UiContentFrame(
                  child: GridView.count(
                    padding: const EdgeInsets.all(UiTokens.pagePadding),
                    crossAxisCount: columns,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.3,
                    children: [
                      for (final m in subjectRegistry) _subjectCard(context, m),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 每个学科的图标与颜色（仅用于入口卡片的视觉区分）。
const Map<String, (IconData, Color)> _subjectStyle = {
  'english': (Icons.translate, Colors.indigo),
  'math': (Icons.calculate, Colors.teal),
  'chinese': (Icons.menu_book, Colors.deepOrange),
  'physics': (Icons.bolt, Colors.blue),
  'chemistry': (Icons.science, Colors.green),
};

Widget _subjectCard(BuildContext context, SubjectModule module) {
  final style = _subjectStyle[module.code.wireName];
  return SubjectCard(
    name: module.displayName,
    icon: style?.$1 ?? Icons.school,
    color: style?.$2 ?? Theme.of(context).colorScheme.primary,
    onTap: () =>
        Navigator.of(context).pushNamed('/subjects/${module.code.wireName}'),
  );
}

/// 学科入口页。未接入的学科显示占位；返回按钮回到入口页（契约第 1 节）。
/// 未登录时直接显示登录页，登录成功后原地进入该学科（不再停在「请先登录」）。
class SubjectEntryPage extends StatelessWidget {
  const SubjectEntryPage({super.key, required this.module, required this.auth});

  final SubjectModule module;
  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    if (!module.hasEntry) {
      return Scaffold(
        appBar: AppBar(title: Text(module.displayName)),
        body: Center(child: Text('${module.displayName}：入口待接入')),
      );
    }
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final userId = auth.userId ?? currentDevUserId();
        if (userId == null) {
          return SubjectLoginPage(auth: auth, subjectName: module.displayName);
        }
        // stage 取登录会话中的学生学段；无则 null（学科用起步学段，S-19-c）。
        final page = module.build(
          userId: userId,
          stage: auth.stage,
          // 每次请求时取当前令牌：刷新后取新值，登出后为 null；
          // HUB_DEV_USER_ID 开发模式没有会话，同样返回 null（S-49-b）。
          sessionToken: () => auth.session?.sessionToken,
          onExit: () => Navigator.of(context).popUntil((r) => r.isFirst),
        );
        if (page != null) return page;
        return Scaffold(
          appBar: AppBar(title: Text(module.displayName)),
          body: Center(child: Text('${module.displayName}：入口待接入')),
        );
      },
    );
  }
}
