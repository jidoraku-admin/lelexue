import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/guardian_consent.dart';
import 'package:lelexue_english/domain/student_identity.dart';

class _NoUser implements StudentIdentity {
  @override
  String? get userId => null;
}

GuardianConsentService svc({
  StudentIdentity? parent,
  Future<int> Function(String, String, String)? submit,
  Future<String?> Function(String, String)? load,
}) => GuardianConsentService(
  parent: parent ?? HubStudentIdentity('p1'),
  submit: submit ?? (a, b, c) async => 201,
  load: load ?? (a, b) async => 'v1',
  currentVersion: 'v1',
  now: () => DateTime.utc(2026, 12, 5),
);

void main() {
  test('家长确认后记录同意', () async {
    final seen = <String>[];
    final o = await svc(
      submit: (p, s, v) async {
        seen.addAll([p, s, v]);
        return 201;
      },
    ).give(studentId: 's1', confirmed: true);
    expect(o.ok, isTrue);
    expect(seen, ['p1', 's1', 'v1']);
    expect(o.record!.givenAt, DateTime.utc(2026, 12, 5));
  });

  test('未勾选或学生为空：不发请求', () async {
    var called = false;
    final s = svc(
      submit: (a, b, c) async {
        called = true;
        return 201;
      },
    );
    expect(
      (await s.give(studentId: 's1', confirmed: false)).error,
      ConsentError.badRequest,
    );
    expect(
      (await s.give(studentId: ' ', confirmed: true)).error,
      ConsentError.badRequest,
    );
    expect(called, isFalse);
  });

  test('未登录家长：拒绝', () async {
    final o = await svc(parent: _NoUser())
        .give(studentId: 's1', confirmed: true);
    expect(o.error, ConsentError.notParent);
  });

  test('网络异常与服务端拒绝', () async {
    final net = await svc(submit: (a, b, c) async => throw Exception('x'))
        .give(studentId: 's1', confirmed: true);
    expect(net.error, ConsentError.network);
    final rej = await svc(submit: (a, b, c) async => 403)
        .give(studentId: 's1', confirmed: true);
    expect(rej.error, ConsentError.rejected);
  });

  test('有效同意：版本一致才算；过期、无记录、失败均未同意', () async {
    expect(await svc().hasValidConsent('s1'), isTrue);
    expect(
      await svc(load: (a, b) async => 'v0').hasValidConsent('s1'),
      isFalse,
    );
    expect(
      await svc(load: (a, b) async => null).hasValidConsent('s1'),
      isFalse,
    );
    expect(
      await svc(load: (a, b) async => throw Exception('x'))
          .hasValidConsent('s1'),
      isFalse,
    );
    expect(await svc(parent: _NoUser()).hasValidConsent('s1'), isFalse);
  });
}
