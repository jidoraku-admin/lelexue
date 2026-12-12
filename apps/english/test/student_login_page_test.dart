import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lelexue_english/domain/http_login_transport.dart';
import 'package:lelexue_english/domain/parent_login.dart';
import 'package:lelexue_english/domain/student_accounts.dart';
import 'package:lelexue_english/ui/student_login_page.dart';
import 'package:material_ui/material_ui.dart';

StudentLoginController _ctl(LoginResponse r, {List<String>? calls}) =>
    StudentLoginController((n, p) async {
      calls?.add(n);
      return r;
    });

Widget _app(
  StudentLoginController c, {
  bool enabled = true,
  void Function(LoginSuccess)? ok,
}) => MaterialApp(
  home: StudentLoginPage(controller: c, enabled: enabled, onSuccess: ok),
);

Future<void> _fill(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('studentLoginName')), 'lele01');
  await t.enterText(find.byKey(const Key('studentLoginPassword')), 'abc123');
  await t.tap(find.byKey(const Key('studentLoginSubmit')));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('学生登录成功回调 userId', (t) async {
    LoginSuccess? got;
    await t.pumpWidget(
      _app(
        _ctl(const LoginResponse(status: 200, userId: 's1', kind: 'STUDENT')),
        ok: (s) => got = s,
      ),
    );
    await _fill(t);
    expect(got?.userId, 's1');
  });

  testWidgets('口令错误：统一提示，不回调', (t) async {
    LoginSuccess? got;
    await t.pumpWidget(
      _app(
        _ctl(const LoginResponse(status: 401, error: 'invalid_credentials')),
        ok: (s) => got = s,
      ),
    );
    await _fill(t);
    expect(find.text('账号或口令不正确'), findsOneWidget);
    expect(got, isNull);
  });

  testWidgets('家长账号（kind=PARENT）不能从学生入口登录', (t) async {
    LoginSuccess? got;
    await t.pumpWidget(
      _app(
        _ctl(const LoginResponse(status: 200, userId: 'p1', kind: 'PARENT')),
        ok: (s) => got = s,
      ),
    );
    await _fill(t);
    expect(find.text('账号或口令不正确'), findsOneWidget);
    expect(got, isNull);
  });

  testWidgets('上线开关关闭：只显示说明，没有输入框', (t) async {
    await t.pumpWidget(
      _app(
        _ctl(const LoginResponse(status: 200, userId: 's1', kind: 'STUDENT')),
        enabled: false,
      ),
    );
    expect(find.byKey(const Key('studentLoginClosed')), findsOneWidget);
    expect(find.byKey(const Key('studentLoginName')), findsNothing);
  });

  test('httpLoginTransport 可指定 type=student', () async {
    Map<String, dynamic>? body;
    final client = MockClient((req) async {
      body = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response('{"userId":"s1","kind":"STUDENT"}', 200);
    });
    final send = httpLoginTransport(
      baseUrl: Uri.parse('https://x.test'),
      type: 'student',
      client: client,
    );
    final r = await send('lele01', 'abc123');
    expect(body?['type'], 'student');
    expect(r.kind, 'STUDENT');
  });
}
