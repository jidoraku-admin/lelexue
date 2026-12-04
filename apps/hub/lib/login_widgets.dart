import 'package:material_ui/material_ui.dart';

import 'auth.dart';

/// 登录状态条：未登录显示"登录"与"家长入口"；已登录显示角色与"退出"。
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
              Icon(s == null ? Icons.person_outline : Icons.verified_user,
                  size: 18),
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
        BuildContext context, AuthController auth, String type) =>
    showDialog<void>(
      context: context,
      builder: (_) => _LoginDialog(auth: auth, type: type),
    );

class _LoginDialog extends StatefulWidget {
  const _LoginDialog({required this.auth, required this.type});

  final AuthController auth;
  final String type;

  @override
  State<_LoginDialog> createState() => _LoginDialogState();
}

class _LoginDialogState extends State<_LoginDialog> {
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
      if (mounted) Navigator.of(context).pop();
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final parent = widget.type == 'parent';
    return AlertDialog(
      title: Text(parent ? '家长登录' : '学生登录'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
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
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!,
                  key: const Key('login-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          key: const Key('login-submit'),
          onPressed: _busy ? null : _submit,
          child: const Text('登录'),
        ),
      ],
    );
  }
}
