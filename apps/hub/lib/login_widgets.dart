import 'package:material_ui/material_ui.dart';
import 'package:shared/about/about_credits_page.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'feedback_wiring.dart' show kAppVersion;
import 'package:shared/widgets/mascot.dart';

import 'auth.dart';

/// 登录状态条（旧样式，保留给需要整行状态的页面）：未登录显示"登录"与"家长入口"；已登录显示角色与"退出"。
/// 身份服务只返回 UserId，不返回昵称，故不显示昵称（identity.md §9.7）。
class LoginStatusBar extends StatelessWidget {
  const LoginStatusBar({super.key, required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final s = auth.session;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Row(
            children: [
              Icon(
                s == null ? Icons.person_outline : Icons.verified_user,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s == null
                      ? '未登录'
                      : (s.kind == AuthKind.parent ? '家长已登录' : '学生已登录'),
                ),
              ),
              if (s == null) ...[
                TextButton(
                  key: const Key('login-student'),
                  onPressed: () => showLoginDialog(context, auth, 'student'),
                  child: const Text('登录'),
                ),
                TextButton(
                  key: const Key('login-parent'),
                  onPressed: () => showLoginDialog(context, auth, 'parent'),
                  child: const Text('家长入口'),
                ),
              ] else
                TextButton(
                  key: const Key('logout'),
                  onPressed: auth.logout,
                  child: const Text('退出'),
                ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> showLoginDialog(
  BuildContext context,
  AuthController auth,
  String type,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(type == 'parent' ? '家长登录' : '学生登录'),
    content: LoginForm(
      auth: auth,
      type: type,
      onSuccess: () => Navigator.of(dialogContext).pop(),
      onCancel: () => Navigator.of(dialogContext).pop(),
    ),
  ),
);

/// 登录表单（登录名、口令、错误提示、登录按钮）。
/// 弹窗与学科入口的登录页共用；登录成功后调用 [onSuccess]。
class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.auth,
    required this.type,
    this.onSuccess,
    this.onCancel,
  });

  final AuthController auth;
  final String type;
  final VoidCallback? onSuccess;

  /// 有值时显示「取消」按钮（弹窗用）。
  final VoidCallback? onCancel;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    widget.auth.clearNotice();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.login(
        type: widget.type,
        loginName: _name.text,
        password: _password.text,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      widget.onSuccess?.call();
    } catch (e) {
      // 任何异常都恢复按钮并给提示（S-57-a）。
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is AuthException
              ? e.message
              : const AuthException('network').message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // S-74-b：账号数据已被删除、本机数据已清除时的提示，首次登录尝试后消失。
        if (widget.auth.notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(widget.auth.notice!,
                key: const Key('login-notice'), style: const TextStyle(fontSize: 14)),
          ),
        // §5.2：圆角填充输入框，左侧图标；错误在框下方一行，不弹窗。
        KeyedSubtree(
          key: const Key('login-name'),
          child: LxTextField(
            controller: _name,
            hint: '登录名',
            icon: Icons.person_outline,
          ),
        ),
        const SizedBox(height: 12),
        KeyedSubtree(
          key: const Key('login-password'),
          child: LxTextField(
            controller: _password,
            hint: '口令',
            icon: Icons.lock_outline,
            obscureText: true,
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(_error!,
                key: const Key('login-error'),
                style: const TextStyle(fontSize: 14, color: LxColors.error)),
          ),
        const SizedBox(height: 16),
        LxButton.primary(
          key: const Key('login-submit'),
          label: _busy ? '登录中' : '登录',
          onPressed: _busy ? null : _submit,
        ),
        if (widget.onCancel != null) ...[
          const SizedBox(height: 8),
          LxButton.secondary(
            label: '取消',
            onPressed: _busy ? null : widget.onCancel,
          ),
        ],
      ],
    );
  }
}

/// 学科入口的登录页：未登录进入学科时直接显示（不再停在「请先登录」空白页），
/// 登录成功后由 [SubjectEntryPage] 监听登录状态，原地进入该学科（回到原页面）。
class SubjectLoginPage extends StatefulWidget {
  const SubjectLoginPage({
    super.key,
    required this.auth,
    required this.subjectName,
    this.closeOnSuccess = false,
  });

  final AuthController auth;
  final String subjectName;

  /// 单独压栈打开时（如首页每日任务卡），登录成功后关闭本页回到来源页（决定 0084）。
  final bool closeOnSuccess;

  @override
  State<SubjectLoginPage> createState() => _SubjectLoginPageState();
}

class _SubjectLoginPageState extends State<SubjectLoginPage> {
  String _type = 'student';

  @override
  Widget build(BuildContext context) {
    final parent = _type == 'parent';
    return Scaffold(
      backgroundColor: LxColors.background,
      appBar: AppBar(title: Text(widget.subjectName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: LxCard(
              large: true,
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Mascot(MascotPose.hello, size: 120)),
                  const SizedBox(height: 8),
                  const Text('欢迎来到乐乐学',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: LxColors.text)),
                  const SizedBox(height: 4),
                  Text(
                    parent ? '家长登录' : '学生登录',
                    key: const Key('subject-login-title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 16, color: LxColors.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '登录后进入${widget.subjectName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 14, color: LxColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  LoginForm(
                    key: ValueKey(_type),
                    auth: widget.auth,
                    type: _type,
                    onSuccess: widget.closeOnSuccess
                        ? () => Navigator.of(context).maybePop()
                        : null,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('subject-login-switch'),
                    onPressed: () =>
                        setState(() => _type = parent ? 'student' : 'parent'),
                    child: Text(parent ? '改用学生登录' : '家长入口'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 打开「关于 · 版权与致谢」（路由名 /about，跨科共用，页面在 packages/shared）。
void openAboutCredits(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    settings: const RouteSettings(name: AboutCreditsPage.routeName),
    builder: (_) => const AboutCreditsPage(appVersion: kAppVersion),
  ));
}

/// 顶栏右侧的账号区（ui-layout-visual.md §3.1）：登录状态并入「我」，不再单独占一整行。
/// 未登录：「登录」与「家长入口」；已登录：「我」菜单（显示角色与「退出」）。
class HubAccountActions extends StatelessWidget {
  const HubAccountActions({super.key, required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final s = auth.session;
        if (s == null) {
          // 未登录：「登录」小按钮 + 「我」图标钮；家长入口移入「我」（§5.1-5）。
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                key: const Key('login-student'),
                onPressed: () => showLoginDialog(context, auth, 'student'),
                child: const Text('登录'),
              ),
              LxIconButton(
                key: const Key('me-entry'),
                icon: Icons.person_outline,
                tooltip: '我',
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (sheetContext) => SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LxButton.secondary(
                            key: const Key('login-parent'),
                            label: '家长入口',
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              showLoginDialog(context, auth, 'parent');
                            },
                          ),
                          const SizedBox(height: 8),
                          LxButton.secondary(
                            key: const Key('about-entry'),
                            label: '关于/版权',
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              openAboutCredits(context);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        return PopupMenuButton<String>(
          key: const Key('me-menu'),
          tooltip: '我',
          icon: const Icon(Icons.person_outline, color: LxColors.text),
          onSelected: (v) {
            if (v == 'logout') auth.logout();
            if (v == 'about') openAboutCredits(context);
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Text(s.kind == AuthKind.parent ? '家长已登录' : '学生已登录'),
            ),
            const PopupMenuItem<String>(
              key: Key('about-entry'),
              value: 'about',
              child: Text('关于/版权'),
            ),
            const PopupMenuItem<String>(
              key: Key('logout'),
              value: 'logout',
              child: Text('退出'),
            ),
          ],
        );
      },
    );
  }
}
