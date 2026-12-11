import 'package:material_ui/material_ui.dart';

import '../domain/parent_login.dart';

/// 家长登录页（WBS 17.1，英语-87，#889）。
/// 只调用 [ParentLoginController]；失败提示不区分「账号不存在」与「口令错误」。
/// 真实传输层（POST /login）待共通 #23 家长登录接口定稿后注入。
class ParentLoginPage extends StatefulWidget {
  const ParentLoginPage({super.key, required this.controller, this.onSuccess});

  final ParentLoginController controller;
  final void Function(LoginSuccess success)? onSuccess;

  @override
  State<ParentLoginPage> createState() => _ParentLoginPageState();
}

/// 错误码到提示文案：统一、不暗示账号是否存在。
String loginErrorText(LoginError e) => switch (e) {
  LoginError.invalidCredentials => '账号或口令不正确',
  LoginError.locked => '尝试次数过多，请稍后再试',
  LoginError.badRequest => '请检查输入后重试',
  LoginError.network => '网络不通，请稍后再试',
};

class _ParentLoginPageState extends State<ParentLoginPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final o = await widget.controller.login(_name.text, _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = o.ok ? null : loginErrorText(o.error!);
    });
    if (o.ok) widget.onSuccess?.call(o.success!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('家长登录')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              key: const Key('parentLoginName'),
              controller: _name,
              decoration: const InputDecoration(labelText: '家长账号'),
            ),
            TextField(
              key: const Key('parentLoginPassword'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: '口令'),
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Text(_message!, key: const Key('parentLoginError')),
            ElevatedButton(
              key: const Key('parentLoginSubmit'),
              onPressed: _busy ? null : _submit,
              child: const Text('登录'),
            ),
          ],
        ),
      ),
    );
  }
}
