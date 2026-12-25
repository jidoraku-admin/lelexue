// S-74-h：同意决定页组件测试（点到底）与 golden。
// 更新截图：flutter test --update-goldens test/consent_decision_page_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/consent_decision_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart' show UiTokens;
import 'package:shared/widgets/widgets.dart' show LxButton;

void _size(WidgetTester t, double w) {
  t.view.physicalSize = Size(w, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _app(ConsentDecisionPage page) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: UiTokens.theme(),
  home: page,
);

void main() {
  testWidgets('拒绝选项写明后果，提交带版本号与选择', (t) async {
    _size(t, 390);
    ConsentChoice? gotChoice;
    String? gotVersion;
    var privacyOpened = 0;
    await t.pumpWidget(
      _app(
        ConsentDecisionPage(
          onOpenPrivacy: () => privacyOpened++,
          onSubmit: (c, p, v) async {
            gotChoice = c;
            gotVersion = v;
            return null;
          },
        ),
      ),
    );
    expect(find.byKey(const Key('consentRefuse')), findsOneWidget);
    expect(find.text('文书版本：v0'), findsOneWidget);
    expect(find.byKey(const Key('consentRefuseConsequence')), findsNothing);
    // 未选择前不能提交。
    expect(
      t.widget<LxButton>(find.byKey(const Key('consentSubmit'))).onPressed,
      isNull,
    );

    await t.tap(find.byKey(const Key('consentPrivacyLink')));
    expect(privacyOpened, 1);

    await t.tap(find.byKey(const Key('consentRefuse')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('consentRefuseConsequence')), findsOneWidget);
    expect(find.textContaining('换设备后不能接着学'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/consent_decision_390.png'),
    );

    await t.enterText(find.byKey(const Key('consentPassword')), 'pw-123456');
    await t.tap(find.byKey(const Key('consentSubmit')));
    await t.pump();
    expect(gotChoice, ConsentChoice.refuse);
    expect(gotVersion, 'v0');
  });

  testWidgets('选同意并提交；失败信息显示', (t) async {
    _size(t, 1280);
    ConsentChoice? gotChoice;
    await t.pumpWidget(
      _app(
        ConsentDecisionPage(
          textVersion: 'v0.2',
          onOpenPrivacy: () {},
          onSubmit: (c, p, v) async {
            gotChoice = c;
            expect(v, 'v0.2');
            return '口令不正确';
          },
        ),
      ),
    );
    await t.tap(find.byKey(const Key('consentGrant')));
    await t.pump();
    await t.tap(find.byKey(const Key('consentSubmit')));
    await t.pump();
    expect(find.text('请输入家长口令'), findsOneWidget);
    await t.enterText(find.byKey(const Key('consentPassword')), 'pw-123456');
    await t.tap(find.byKey(const Key('consentSubmit')));
    await t.pump();
    expect(gotChoice, ConsentChoice.grant);
    expect(find.text('口令不正确'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/consent_decision_1280.png'),
    );
  });
}
