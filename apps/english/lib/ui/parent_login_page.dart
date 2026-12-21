import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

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

/// 改口令错误码到提示文案。
String changePasswordErrorText(ChangePasswordError e) => switch (e) {
  ChangePasswordError.notSignedIn => '登录已失效，请重新登录',
  ChangePasswordError.invalidNewPassword => '新口令需 8–32 位，且不能与账号相同',
  ChangePasswordError.invalidCredentials => '原口令不正确',
  ChangePasswordError.locked => '尝试次数过多，请稍后再试',
  ChangePasswordError.network => '网络不通，请稍后再试',
};

class _ParentLoginPageState extends State<ParentLoginPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _newPassword = TextEditingController();
  bool _busy = false;
  String? _message;
  LoginSuccess? _pending; // 服务端要求先改口令时暂存

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _newPassword.dispose();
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
    if (!o.ok) return;
    if (o.success!.mustChangePassword) {
      setState(() => _pending = o.success);
      return;
    }
    widget.onSuccess?.call(o.success!);
  }

  Future<void> _change() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final e = await widget.controller.changePassword(
      _name.text,
      _password.text,
      _newPassword.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = e == null ? null : changePasswordErrorText(e);
    });
    if (e == null) widget.onSuccess?.call(_pending!);
  }

  @override
  Widget build(BuildContext context) {
    if (_pending != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('请先修改口令')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                key: const Key('parentNewPassword'),
                controller: _newPassword,
                obscureText: true,
                decoration: const InputDecoration(labelText: '新口令'),
              ),
              const SizedBox(height: 16),
              if (_message != null)
                Text(_message!, key: const Key('parentChangeError')),
              LxButton.primary(
                key: const Key('parentChangeSubmit'),
                label: '修改口令',
                onPressed: _busy ? null : _change,
              ),
            ],
          ),
        ),
      );
    }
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
            LxButton.primary(
              key: const Key('parentLoginSubmit'),
              label: '登录',
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
