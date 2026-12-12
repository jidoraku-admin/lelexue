import 'student_accounts.dart';

/// 冻结与注销（WBS 17.5，英语-96，#897）。
///
/// 依据：english-features.md §12「家长可以随时冻结或注销名下学生账号，
/// 注销后数据按删除规则处理」。MVP 最小集：
/// - 冻结：可恢复，学生不能登录，学习数据保留；
/// - 注销：不可恢复，服务端注销成功后清除该学生的本地英语学习数据；
/// - 只有所属家长能发起，学生端不提供入口；注销需家长再次确认（输入学生登录名）。
/// 英语只做客户端；身份服务的冻结/注销接口由共通（#23）提供，这里只定义传输层形状，
/// 错误码沿用 identity.md §8.5（forbidden、not_found）。
enum LifecycleAction { freeze, unfreeze, delete }

enum LifecycleError {
  forbidden,
  notFound,
  confirmMismatch,
  network,
  badRequest,
}

class LifecycleOutcome {
  const LifecycleOutcome.success() : error = null;
  const LifecycleOutcome.failure(LifecycleError this.error);
  final LifecycleError? error;
  bool get ok => error == null;
}

/// 传输层：POST /parents/{parentId}/students/{studentId}/{freeze|unfreeze|delete}。
typedef LifecycleTransport =
    Future<AdminResponse> Function(
      String parentId,
      String studentId,
      LifecycleAction action,
    );

/// 清除某学生在本机的英语学习数据（进度、错题、埋点队列等）。
typedef LocalDataWipe = Future<void> Function(String studentId);

LifecycleError _map(AdminResponse r) => switch (r.error) {
  'forbidden' => LifecycleError.forbidden,
  'not_found' => LifecycleError.notFound,
  _ => LifecycleError.badRequest,
};

String normaliseConfirm(String s) => s.trim().toLowerCase();

class AccountLifecycleService {
  AccountLifecycleService({
    required this.parentId,
    required this.transport,
    required this.wipeLocal,
  });

  /// 当前登录家长的 userId；未登录为 null。
  final String? parentId;
  final LifecycleTransport transport;
  final LocalDataWipe wipeLocal;

  Future<LifecycleOutcome> freeze(String studentId) =>
      _call(studentId, LifecycleAction.freeze);

  Future<LifecycleOutcome> unfreeze(String studentId) =>
      _call(studentId, LifecycleAction.unfreeze);

  /// 注销：[confirmName] 必须等于学生登录名（家长二次确认）。
  /// 服务端成功后才清本地数据；服务端失败则保留，可重试。
  Future<LifecycleOutcome> delete({
    required String studentId,
    required String loginName,
    required String confirmName,
  }) async {
    if (normaliseConfirm(confirmName) != normaliseConfirm(loginName)) {
      return const LifecycleOutcome.failure(LifecycleError.confirmMismatch);
    }
    final r = await _call(studentId, LifecycleAction.delete);
    if (r.ok) await wipeLocal(studentId);
    return r;
  }

  Future<LifecycleOutcome> _call(String studentId, LifecycleAction a) async {
    final pid = parentId;
    if (pid == null) {
      return const LifecycleOutcome.failure(LifecycleError.forbidden);
    }
    final AdminResponse r;
    try {
      r = await transport(pid, studentId, a);
    } catch (_) {
      return const LifecycleOutcome.failure(LifecycleError.network);
    }
    if (r.status == 200 || r.status == 204) {
      return const LifecycleOutcome.success();
    }
    return LifecycleOutcome.failure(_map(r));
  }
}
