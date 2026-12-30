// 本课没有「闯」：UnitTile 只显示学、练两盏灯；unlockAll 下「未开放」不显示锁。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/widgets.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: UiTokens.theme(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('没有闯：小灯只有学、练', (tester) async {
    final s = judgeLessonLamps(
      const LessonLampFacts(
        learned: true,
        practiced: false,
        dared: false,
        hasDare: false,
      ),
    );
    expect(s.dareApplicable, isFalse);
    await tester.pumpWidget(
      _wrap(
        UnitTile(
          subject: 'chinese',
          title: '第 5 课',
          onTap: () {},
          lights: s.lights,
          lightsApplicable: s.applicableFlags,
        ),
      ),
    );
    expect(find.text('学'), findsOneWidget);
    expect(find.text('练'), findsOneWidget);
    expect(find.text('闯'), findsNothing);
  });

  testWidgets('有闯：三盏灯；不传 lightsApplicable 也是三盏', (tester) async {
    await tester.pumpWidget(
      _wrap(
        UnitTile(
          subject: 'chinese',
          title: '第 1 课',
          onTap: () {},
          lights: const [true, false, false],
        ),
      ),
    );
    expect(find.text('闯'), findsOneWidget);
  });

  testWidgets('锁：未开放显示锁；unlockAll 不显示锁且可点', (tester) async {
    var taps = 0;
    Widget tile(bool unlockAll) => _wrap(
          UnitTile(
            subject: 'math',
            title: 'u',
            status: UnitStatus.locked,
            unlockAll: unlockAll,
            onTap: () => taps++,
          ),
        );
    await tester.pumpWidget(tile(false));
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    await tester.pumpWidget(tile(true));
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    await tester.tap(find.text('u'));
    expect(taps, 1);
  });
}
