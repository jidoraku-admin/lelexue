import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../domain/account_lifecycle.dart';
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
    this.lifecycle,
  });

  final StudentAdminService service;
  final String Function() newStudentId;
  final void Function(String studentId)? onCreated;

  /// 冻结/注销服务（WBS 17.5）；为空时不显示该区。
  final AccountLifecycleService? lifecycle;

  @override
  State<StudentAdminPage> createState() => _StudentAdminPageState();
}

/// 错误码到提示文案。
String studentAdminErrorText(StudentAdminError e) => switch (e) {
  StudentAdminError.badRequest => '登录名需 4–16 位小写字母或数字，口令需 6–32 位且不能与登录名相同',
  StudentAdminError.loginNameTaken => '这个登录名已被使用，请换一个',
  StudentAdminError.noSeat => '学生名额已满',
  StudentAdminError.forbidden => '登录已失效或无权操作，请重新登录',
  StudentAdminError.notFound => '找不到该学生账号',
  StudentAdminError.network => '网络不通，请稍后再试',
};

String lifecycleErrorText(LifecycleError e) => switch (e) {
  LifecycleError.forbidden => '登录已失效或无权操作，请重新登录',
  LifecycleError.notFound => '找不到该学生账号',
  LifecycleError.confirmMismatch => '输入的登录名不一致，未注销',
  LifecycleError.network => '网络不通，请稍后再试',
  LifecycleError.badRequest => '操作失败，请稍后再试',
};

class _StudentAdminPageState extends State<StudentAdminPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;
  String? _lastStudentId;
  String? _loginName;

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
      if (o.ok) {
        _lastStudentId = o.userId;
        _loginName = _name.text;
      }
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

  Future<void> _lifecycle(LifecycleAction a) async {
    final svc = widget.lifecycle!;
    final id = _lastStudentId;
    if (id == null) {
      setState(() => _message = '请先创建学生账号');
      return;
    }
    var confirmName = '';
    final confirmCtrl = TextEditingController();
    if (a == LifecycleAction.delete) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('注销学生账号'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('注销后无法恢复，本机学习数据将被清除。请输入该学生的登录名确认。'),
              const SizedBox(height: 12),
              LxTextField(
                key: const Key('lifecycleConfirmName'),
                controller: confirmCtrl,
                hint: '学生登录名',
                onChanged: (v) => confirmName = v,
              ),
            ],
          ),
          actions: [
            LxButton.secondary(
              key: const Key('lifecycleCancel'),
              onPressed: () => Navigator.of(c).pop(false),
              label: '取消',
              expand: false,
            ),
            LxButton.primary(
              key: const Key('lifecycleConfirm'),
              onPressed: () => Navigator.of(c).pop(true),
              label: '确认注销',
              expand: false,
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    final o = switch (a) {
      LifecycleAction.freeze => await svc.freeze(id),
      LifecycleAction.unfreeze => await svc.unfreeze(id),
      LifecycleAction.delete => await svc.delete(
        studentId: id,
        loginName: _loginName ?? '',
        confirmName: confirmName,
      ),
    };
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = o.ok
          ? switch (a) {
              LifecycleAction.freeze => '账号已冻结',
              LifecycleAction.unfreeze => '账号已恢复',
              LifecycleAction.delete => '账号已注销，本机数据已清除',
            }
          : lifecycleErrorText(o.error!);
      if (o.ok && a == LifecycleAction.delete) _lastStudentId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学生账号')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            LxTextField(
              key: const Key('studentAdminName'),
              controller: _name,
              hint: '学生登录名',
            ),
            const SizedBox(height: 12),
            LxTextField(
              key: const Key('studentAdminPassword'),
              controller: _password,
              obscureText: true,
              hint: '口令（6–32 位）',
            ),
            const SizedBox(height: 16),
            if (_message != null)
              Text(_message!, key: const Key('studentAdminMessage')),
            LxButton.primary(
              key: const Key('studentAdminCreate'),
              onPressed: _busy ? null : _create,
              label: '创建学生账号',
            ),
            LxButton.secondary(
              key: const Key('studentAdminReset'),
              onPressed: _busy ? null : _reset,
              label: '重置口令',
            ),
            if (widget.lifecycle != null) ...[
              LxButton.secondary(
                key: const Key('studentAdminFreeze'),
                onPressed: _busy
                    ? null
                    : () => _lifecycle(LifecycleAction.freeze),
                label: '冻结账号',
              ),
              LxButton.secondary(
                key: const Key('studentAdminUnfreeze'),
                onPressed: _busy
                    ? null
                    : () => _lifecycle(LifecycleAction.unfreeze),
                label: '恢复账号',
              ),
              LxButton.secondary(
                key: const Key('studentAdminDelete'),
                onPressed: _busy
                    ? null
                    : () => _lifecycle(LifecycleAction.delete),
                label: '注销账号',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
