import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/parent_login.dart';
import '../domain/student_accounts.dart';
import 'parent_login_page.dart' show loginErrorText;

/// 学生登录页（WBS 17.2，英语-67，EN-T-087，#893）。
/// 只调用 [StudentLoginController]；学生不能自行注册或改口令，页面不提供入口。
/// 上线开关 [enabled]（2027-01-02 前为 false，决定 0028）关闭时只显示说明、不发请求。
/// 失败提示与家长登录一致，不暗示账号是否存在。
class StudentLoginPage extends StatefulWidget {
  const StudentLoginPage({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onSuccess,
  });

  final StudentLoginController controller;
  final bool enabled;
  final void Function(LoginSuccess success)? onSuccess;

  @override
  State<StudentLoginPage> createState() => _StudentLoginPageState();
}

class _StudentLoginPageState extends State<StudentLoginPage> {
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
    if (!widget.enabled) {
      return Scaffold(
        appBar: AppBar(title: const Text('学生登录')),
        body: const Center(
          key: Key('studentLoginClosed'),
          child: Text('学生登录暂未开放，请家长帮忙登录'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('学生登录')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              key: const Key('studentLoginName'),
              controller: _name,
              decoration: const InputDecoration(labelText: '登录名'),
            ),
            TextField(
              key: const Key('studentLoginPassword'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: '口令'),
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Text(_message!, key: const Key('studentLoginError')),
            LxButton.primary(
              key: const Key('studentLoginSubmit'),
              label: '登录',
              onPressed: _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
