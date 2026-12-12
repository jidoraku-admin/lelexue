import 'student_identity.dart';

/// 监护人同意记录（WBS 17.9，英语-114，#911）。
///
/// 依据：0029 第 2 条（家长账号登录后确认，不做实名核验）、0006 A2。
/// 只做客户端：必须由已登录的家长身份提交；未取得同意前不得为学生启用
/// 数据收集。服务端接口（identity S-15-g）与法务对同意方式的确认待后续。
/// 任何读取失败都按「未同意」处理（宁严不松）。

/// 一次同意记录；文本版本更新后需重新同意。
class ConsentRecord {
  const ConsentRecord({
    required this.studentId,
    required this.version,
    required this.givenAt,
  });
  final String studentId;
  final String version;
  final DateTime givenAt;
}

enum ConsentError { notParent, badRequest, network, rejected }

class ConsentOutcome {
  const ConsentOutcome.success(ConsentRecord this.record) : error = null;
  const ConsentOutcome.failure(ConsentError this.error) : record = null;
  final ConsentRecord? record;
  final ConsentError? error;
  bool get ok => record != null;
}

/// 传输层：提交同意。返回 HTTP 状态码；网络异常抛出。
typedef SubmitConsentTransport = Future<int> Function(
  String parentId,
  String studentId,
  String version,
);

/// 传输层：读取已记录的同意版本，没有记录返回 null。
typedef LoadConsentTransport = Future<String?> Function(
  String parentId,
  String studentId,
);

class GuardianConsentService {
  GuardianConsentService({
    required this.parent,
    required this.submit,
    required this.load,
    required this.currentVersion,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final StudentIdentity parent;
  final SubmitConsentTransport submit;
  final LoadConsentTransport load;
  final String currentVersion;
  final DateTime Function() _now;

  /// 家长勾选确认后调用。[confirmed] 为 false 不发请求。
  Future<ConsentOutcome> give({
    required String studentId,
    required bool confirmed,
  }) async {
    final pid = parent.userId;
    if (pid == null) {
      return const ConsentOutcome.failure(ConsentError.notParent);
    }
    if (!confirmed || studentId.trim().isEmpty) {
      return const ConsentOutcome.failure(ConsentError.badRequest);
    }
    final int status;
    try {
      status = await submit(pid, studentId, currentVersion);
    } catch (_) {
      return const ConsentOutcome.failure(ConsentError.network);
    }
    if (status == 200 || status == 201) {
      return ConsentOutcome.success(
        ConsentRecord(
          studentId: studentId,
          version: currentVersion,
          givenAt: _now(),
        ),
      );
    }
    return const ConsentOutcome.failure(ConsentError.rejected);
  }

  /// 已对当前版本同意才返回 true；未登录、无记录、版本过期、读取失败均为 false。
  Future<bool> hasValidConsent(String studentId) async {
    final pid = parent.userId;
    if (pid == null) return false;
    try {
      return await load(pid, studentId) == currentVersion;
    } catch (_) {
      return false;
    }
  }
}
