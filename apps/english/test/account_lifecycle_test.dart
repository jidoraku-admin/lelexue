import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/account_lifecycle.dart';
import 'package:lelexue_english/domain/student_accounts.dart';

// WBS 17.5（EN-T-090）：冻结与注销。
void main() {
  final calls = <String>[];
  final wiped = <String>[];
  AccountLifecycleService make({
    String? parent = 'p1',
    AdminResponse? resp,
    bool throws = false,
  }) {
    calls.clear();
    wiped.clear();
    return AccountLifecycleService(
      parentId: parent,
      transport: (p, s, a) async {
        calls.add('$p/$s/${a.name}');
        if (throws) throw Exception('net');
        return resp ?? const AdminResponse(status: 200);
      },
      wipeLocal: (s) async => wiped.add(s),
    );
  }

  test('冻结与恢复调用对应接口，不清本地数据', () async {
    final s = make();
    expect((await s.freeze('s1')).ok, isTrue);
    expect((await s.unfreeze('s1')).ok, isTrue);
    expect(calls, ['p1/s1/freeze', 'p1/s1/unfreeze']);
    expect(wiped, isEmpty);
  });

  test('未登录家长不能操作', () async {
    final s = make(parent: null);
    expect((await s.freeze('s1')).error, LifecycleError.forbidden);
    expect(calls, isEmpty);
  });

  test('注销需二次确认，不匹配不发请求', () async {
    final s = make();
    final r = await s.delete(
      studentId: 's1',
      loginName: 'lele01',
      confirmName: 'lele02',
    );
    expect(r.error, LifecycleError.confirmMismatch);
    expect(calls, isEmpty);
    expect(wiped, isEmpty);
  });

  test('注销成功后清本地数据（确认忽略大小写与空格）', () async {
    final s = make();
    final r = await s.delete(
      studentId: 's1',
      loginName: 'lele01',
      confirmName: ' LELE01 ',
    );
    expect(r.ok, isTrue);
    expect(calls, ['p1/s1/delete']);
    expect(wiped, ['s1']);
  });

  test('失败保留本地数据，错误码映射', () async {
    var s = make(resp: const AdminResponse(status: 403, error: 'forbidden'));
    final r = await s.delete(
      studentId: 's1',
      loginName: 'lele01',
      confirmName: 'lele01',
    );
    expect(r.error, LifecycleError.forbidden);
    expect(wiped, isEmpty);
    s = make(resp: const AdminResponse(status: 404, error: 'not_found'));
    expect((await s.freeze('s1')).error, LifecycleError.notFound);
    s = make(throws: true);
    expect((await s.freeze('s1')).error, LifecycleError.network);
  });
}
