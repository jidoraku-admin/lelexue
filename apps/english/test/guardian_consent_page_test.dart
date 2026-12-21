import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'package:lelexue_english/domain/guardian_consent.dart';
import 'package:lelexue_english/ui/guardian_consent_page.dart';

void main() {
  Widget host(GuardianConsentPage p) => MaterialApp(home: p);

  testWidgets('未勾选时提交按钮不可用', (t) async {
    await t.pumpWidget(
      host(
        GuardianConsentPage(
          studentId: 's1',
          onSubmit: (_, _) async =>
              const ConsentOutcome.failure(ConsentError.badRequest),
        ),
      ),
    );
    final b = t.widget<LxButton>(find.byKey(const Key('consentSubmit')));
    expect(b.onPressed, isNull);
  });

  testWidgets('勾选并输入口令后提交成功回调', (t) async {
    ConsentRecord? done;
    String? sent;
    await t.pumpWidget(
      host(
        GuardianConsentPage(
          studentId: 's1',
          onSubmit: (pw, c) async {
            sent = pw;
            return ConsentOutcome.success(
              ConsentRecord(
                studentId: 's1',
                version: 'v1',
                givenAt: DateTime(2026),
              ),
            );
          },
          onDone: (r) => done = r,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('consentCheck')));
    await t.enterText(find.byKey(const Key('consentPassword')), 'secret12');
    await t.pump();
    await t.tap(find.byKey(const Key('consentSubmit')));
    await t.pumpAndSettle();
    expect(sent, 'secret12');
    expect(done?.version, 'v1');
  });

  testWidgets('被拒绝显示提示且不回调', (t) async {
    ConsentRecord? done;
    await t.pumpWidget(
      host(
        GuardianConsentPage(
          studentId: 's1',
          onSubmit: (_, _) async =>
              const ConsentOutcome.failure(ConsentError.rejected),
          onDone: (r) => done = r,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('consentCheck')));
    await t.enterText(find.byKey(const Key('consentPassword')), 'x');
    await t.pump();
    await t.tap(find.byKey(const Key('consentSubmit')));
    await t.pumpAndSettle();
    expect(find.text(consentErrorText(ConsentError.rejected)), findsOneWidget);
    expect(done, isNull);
  });
}
