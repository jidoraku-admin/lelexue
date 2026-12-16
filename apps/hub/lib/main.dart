import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/persistent_progress_storage.dart';

import 'package:shared/growth/growth_summary.dart';

import 'auth.dart';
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
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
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

/// 入口页：登录状态条 + 五张学科卡片（契约第 1 节）。
class HubHomePage extends StatelessWidget {
  const HubHomePage({super.key, required this.auth});

  final AuthController auth;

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
          LoginStatusBar(auth: auth),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 720 ? 3 : 2;
                return GridView.count(
                  padding: const EdgeInsets.all(16),
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    for (final m in subjectRegistry) _SubjectCard(module: m),
                  ],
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

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.module});

  final SubjectModule module;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _subjectStyle[module.code.wireName];
    final color = style?.$2 ?? theme.colorScheme.primary;
    final icon = style?.$1 ?? Icons.school;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .pushNamed('/subjects/${module.code.wireName}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 10),
              Text(module.displayName, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '进入学习',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
