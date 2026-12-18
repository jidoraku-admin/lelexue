import 'package:material_ui/material_ui.dart';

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
        TextField(
          key: const Key('login-name'),
          controller: _name,
          decoration: const InputDecoration(labelText: '登录名'),
        ),
        TextField(
          key: const Key('login-password'),
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: '口令'),
          onSubmitted: (_) => _busy ? null : _submit(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              key: const Key('login-error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.onCancel != null)
              TextButton(
                onPressed: _busy ? null : widget.onCancel,
                child: const Text('取消'),
              ),
            const SizedBox(width: 8),
            FilledButton(
              key: const Key('login-submit'),
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? '登录中' : '登录'),
            ),
          ],
        ),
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
  });

  final AuthController auth;
  final String subjectName;

  @override
  State<SubjectLoginPage> createState() => _SubjectLoginPageState();
}

class _SubjectLoginPageState extends State<SubjectLoginPage> {
  String _type = 'student';

  @override
  Widget build(BuildContext context) {
    final parent = _type == 'parent';
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.subjectName)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  parent ? '家长登录' : '学生登录',
                  key: const Key('subject-login-title'),
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '登录后进入${widget.subjectName}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                LoginForm(key: ValueKey(_type), auth: widget.auth, type: _type),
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
    );
  }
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
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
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
            ],
          );
        }
        return PopupMenuButton<String>(
          key: const Key('me-menu'),
          tooltip: '我',
          icon: const Icon(Icons.account_circle_outlined),
          onSelected: (v) {
            if (v == 'logout') auth.logout();
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Text(s.kind == AuthKind.parent ? '家长已登录' : '学生已登录'),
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
