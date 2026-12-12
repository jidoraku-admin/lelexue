import 'parent_login.dart';
import 'student_identity.dart';

/// 家长与学生从属（WBS 17.2，英语-67，#893）。
///
/// 依据：identity.md §8（学生登录）、§8.5（登录名与口令、错误码）。
/// 英语只做客户端：校验输入、调用传输层、映射错误码。学生不能自行注册、
/// 自改口令；创建与重置只由所属家长发起（服务端校验归属）。
/// 学生登录对外开放时间 2027-01-02（决定 0028），开关由调用方控制。

/// 学生登录名：4–16 位小写字母与数字（§8.5）。
final RegExp _studentName = RegExp(r'^[a-z0-9]{4,16}$');

/// 保留词（§8.5）。
const Set<String> reservedLoginNames = {
  'admin',
  'root',
  'system',
  'support',
  'test',
};

bool isStudentLoginName(String raw) {
  final n = normaliseLoginName(raw);
  return _studentName.hasMatch(n) && !reservedLoginNames.contains(n);
}

/// 学生口令：6–32 位，不得与登录名相同（§8.5）。
bool isStudentPassword(String password, String loginName) =>
    password.length >= 6 &&
    password.length <= 32 &&
    password != normaliseLoginName(loginName);

/// 家长创建/重置学生账号的失败原因（§8.5 错误码）。
enum StudentAdminError {
  badRequest,
  loginNameTaken,
  noSeat,
  forbidden,
  notFound,
  network,
}

class StudentAdminOutcome {
  const StudentAdminOutcome.success(String this.userId) : error = null;
  const StudentAdminOutcome.failure(StudentAdminError this.error)
    : userId = null;
  final String? userId;
  final StudentAdminError? error;
  bool get ok => error == null;
}

class AdminResponse {
  const AdminResponse({required this.status, this.userId, this.error});
  final int status;
  final String? userId;
  final String? error;
}

/// 创建学生：POST /parents/{parentId}/students。
typedef CreateStudentTransport = Future<AdminResponse> Function(
  String parentId,
  String studentId,
  String loginName,
  String? password,
);

/// 重置口令：POST /parents/{parentId}/students/{studentId}/password。
typedef ResetPasswordTransport = Future<AdminResponse> Function(
  String parentId,
  String studentId,
  String password,
);

StudentAdminError _mapAdminError(AdminResponse r) => switch (r.error) {
  'login_name_taken' => StudentAdminError.loginNameTaken,
  'no_seat' => StudentAdminError.noSeat,
  'forbidden' => StudentAdminError.forbidden,
  'not_found' => StudentAdminError.notFound,
  _ => StudentAdminError.badRequest,
};

/// 家长侧：创建学生账号、重置学生口令。需要家长已登录。
class StudentAdminService {
  StudentAdminService({
    required this.parent,
    required this.create,
    required this.reset,
  });

  final StudentIdentity parent;
  final CreateStudentTransport create;
  final ResetPasswordTransport reset;

  Future<StudentAdminOutcome> createStudent({
    required String studentId,
    required String loginName,
    String? password,
  }) async {
    final pid = parent.userId;
    if (pid == null) {
      return const StudentAdminOutcome.failure(StudentAdminError.forbidden);
    }
    if (!isStudentLoginName(loginName) ||
        (password != null && !isStudentPassword(password, loginName))) {
      return const StudentAdminOutcome.failure(StudentAdminError.badRequest);
    }
    final AdminResponse r;
    try {
      r = await create(
        pid,
        studentId,
        normaliseLoginName(loginName),
        password,
      );
    } catch (_) {
      return const StudentAdminOutcome.failure(StudentAdminError.network);
    }
    if (r.status == 201 && r.userId != null) {
      return StudentAdminOutcome.success(r.userId!);
    }
    return StudentAdminOutcome.failure(_mapAdminError(r));
  }

  /// [loginName] 用于本地校验「口令不得与登录名相同」。
  Future<StudentAdminOutcome> resetPassword({
    required String studentId,
    required String loginName,
    required String newPassword,
  }) async {
    final pid = parent.userId;
    if (pid == null) {
      return const StudentAdminOutcome.failure(StudentAdminError.forbidden);
    }
    if (!isStudentPassword(newPassword, loginName)) {
      return const StudentAdminOutcome.failure(StudentAdminError.badRequest);
    }
    final AdminResponse r;
    try {
      r = await reset(pid, studentId, newPassword);
    } catch (_) {
      return const StudentAdminOutcome.failure(StudentAdminError.network);
    }
    if (r.status == 200) return StudentAdminOutcome.success(studentId);
    return StudentAdminOutcome.failure(_mapAdminError(r));
  }
}

/// 学生登录控制器：只接受 kind=STUDENT；作为 [StudentIdentity] 供英语读取 userId。
/// [enabled] 为上线开关（2027-01-02 前为 false），关闭时不发请求。
class StudentLoginController implements StudentIdentity {
  StudentLoginController(this._transport, {this.enabled = true});

  final LoginTransport _transport;
  final bool enabled;
  String? _userId;

  @override
  String? get userId => _userId;

  Future<LoginOutcome> login(String loginName, String password) async {
    if (!enabled ||
        !isStudentLoginName(loginName) ||
        !isStudentPassword(password, loginName)) {
      return const LoginOutcome.failure(LoginError.invalidCredentials);
    }
    final LoginResponse r;
    try {
      r = await _transport(normaliseLoginName(loginName), password);
    } catch (_) {
      return const LoginOutcome.failure(LoginError.network);
    }
    if (r.status == 200 && r.userId != null && r.kind == 'STUDENT') {
      _userId = r.userId;
      return LoginOutcome.success(
        LoginSuccess(userId: r.userId!, kind: r.kind!),
      );
    }
    if (r.status == 200) {
      return const LoginOutcome.failure(LoginError.invalidCredentials);
    }
    return LoginOutcome.failure(switch (r.error) {
      'locked' => LoginError.locked,
      'bad_request' => LoginError.badRequest,
      _ => LoginError.invalidCredentials,
    });
  }

  void logout() => _userId = null;
}
