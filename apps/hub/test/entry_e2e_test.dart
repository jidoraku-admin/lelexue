import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_hub/auth.dart';
import 'package:lelexue_hub/main.dart';
import 'package:lelexue_hub/registry.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

/// S-18-g：五科入口端到端（hub 登录 → 入口页 → 各科入口）。
void main() {
  for (final module in subjectRegistry) {
    final name = module.code.wireName;

    testWidgets('$name：学生登录后点击卡片进入学科入口', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = _Client();
      await tester.pumpWidget(HubApp(auth: AuthController(client)));

      // 未登录：入口页可见，状态条为未登录。
      expect(find.text('未登录'), findsOneWidget);

      // 登录。
      await tester.tap(find.byKey(const Key('login-student')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('login-name')), 'kid1');
      await tester.enterText(find.byKey(const Key('login-password')), 'pw');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();
      expect(client.logins, 1);
      expect(find.text('未登录'), findsNothing);

      // 点击学科卡片。
      await tester.tap(find.text(module.displayName).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 不是占位页，也不是“请先登录”。
      expect(find.text('${module.displayName}：入口待接入'), findsNothing);
      expect(find.text('请先登录'), findsNothing);
      expect(find.byType(SubjectEntryPage), findsOneWidget);
    });
  }

  test('五科入口全部已接入', () {
    expect(subjectRegistry.length, 5);
    expect(subjectRegistry.every((m) => m.hasEntry), isTrue);
    expect(
      subjectRegistry.map((m) => m.code).toSet(),
      SubjectCode.values.toSet(),
    );
  });
}

class _Client implements AuthClient {
  int logins = 0;

  @override
  Future<AuthSession> login({
    required String type,
    required String loginName,
    required String password,
  }) async {
    logins++;
    return AuthSession(
      userId: UserId('s-1'),
      kind: AuthKind.student,
      sessionToken: 'tok',
    );
  }

  @override
  Future<void> logout(String sessionToken) async {}
}
