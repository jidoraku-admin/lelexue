// MA-106（走查 C9）：结算页上休息提醒出现时，不压住下面的「学到了什么」卡片。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/rest_reminder.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('休息提醒显示后在内容上方，两者不重叠，关闭后消失', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RestReminderBanner(
            after: Duration(seconds: 1),
            child: SizedBox.expand(key: Key('body')),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await t.pump(const Duration(seconds: 2));
    final banner = t.getRect(find.byKey(const Key('rest-reminder')));
    final body = t.getRect(find.byKey(const Key('body')));
    expect(banner.bottom <= body.top + 0.01, isTrue);
    await t.tap(find.byKey(const Key('rest-dismiss')));
    await t.pump();
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    await t.pump(const Duration(seconds: 2));
  });
}
