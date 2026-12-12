import 'package:material_ui/material_ui.dart';

import '../domain/student_accounts.dart';

/// 家长侧：创建学生账号与重置学生口令的界面（WBS 17.2，英语-67，EN-T-087，#893）。
/// 只调用 [StudentAdminService]；校验与归属由服务与服务端负责。
/// 创建时学生 id 由 [newStudentId] 生成（调用方提供，便于测试与服务端幂等）。
class StudentAdminPage extends StatefulWidget {
  const StudentAdminPage({
    super.key,
    required this.service,
    required this.newStudentId,
    this.onCreated,
  });

  final StudentAdminService service;
  final String Function() newStudentId;
  final void Function(String studentId)? onCreated;

  @override
  State<StudentAdminPage> createState() => _StudentAdminPageState();
}

/// 错误码到提示文案。
String studentAdminErrorText(StudentAdminError e) => switch (e) {
  StudentAdminError.badRequest =>
    '登录名需 4–16 位小写字母或数字，口令需 6–32 位且不能与登录名相同',
  StudentAdminError.loginNameTaken => '这个登录名已被使用，请换一个',
  StudentAdminError.noSeat => '学生名额已满',
  StudentAdminError.forbidden => '登录已失效或无权操作，请重新登录',
  StudentAdminError.notFound => '找不到该学生账号',
  StudentAdminError.network => '网络不通，请稍后再试',
};

class _StudentAdminPageState extends State<StudentAdminPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;
  String? _lastStudentId;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<StudentAdminOutcome> Function() action,
    String okText,
    void Function(String id)? onOk,
  ) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final o = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = o.ok ? okText : studentAdminErrorText(o.error!);
      if (o.ok) _lastStudentId = o.userId;
    });
    if (o.ok) onOk?.call(o.userId!);
  }

  Future<void> _create() {
    final pw = _password.text;
    return _run(
      () => widget.service.createStudent(
        studentId: widget.newStudentId(),
        loginName: _name.text,
        password: pw.isEmpty ? null : pw,
      ),
      '学生账号已创建',
      widget.onCreated,
    );
  }

  Future<void> _reset() {
    final id = _lastStudentId;
    if (id == null) {
      setState(() => _message = '请先创建学生账号');
      return Future.value();
    }
    return _run(
      () => widget.service.resetPassword(
        studentId: id,
        loginName: _name.text,
        newPassword: _password.text,
      ),
      '口令已重置',
      null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学生账号')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              key: const Key('studentAdminName'),
              controller: _name,
              decoration: const InputDecoration(labelText: '学生登录名'),
            ),
            TextField(
              key: const Key('studentAdminPassword'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: '口令（6–32 位）'),
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Text(_message!, key: const Key('studentAdminMessage')),
            ElevatedButton(
              key: const Key('studentAdminCreate'),
              onPressed: _busy ? null : _create,
              child: const Text('创建学生账号'),
            ),
            OutlinedButton(
              key: const Key('studentAdminReset'),
              onPressed: _busy ? null : _reset,
              child: const Text('重置口令'),
            ),
          ],
        ),
      ),
    );
  }
}
