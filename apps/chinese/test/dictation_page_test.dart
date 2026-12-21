import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxIconButton;

CharCard _c(String ch, String word) => CharCard(
  char: ch,
  pinyin: 'p',
  radical: 'r',
  radicalName: '',
  strokeCount: 3,
  structure: '左右',
  meaning: 'm',
  words: [word],
);

Future<void> _round(WidgetTester t, {required bool correct}) async {
  await t.tap(find.byKey(const ValueKey('dictation-to-write')));
  await t.pump();
  await t.tap(find.byKey(const ValueKey('dictation-written')));
  await t.pump();
  await t.tap(
    find.byKey(ValueKey(correct ? 'dictation-right' : 'dictation-again')),
  );
  await t.pump();
}

void main() {
  testWidgets('听写：听词、写、翻卡；再看看重听一轮；无分数计时', (t) async {
    final spoken = <String>[];
    Set<String>? reported;
    await t.pumpWidget(
      MaterialApp(
        home: DictationPage(
          cards: [_c('清', '清水'), _c('晴', '晴天')],
          onSpeak: spoken.add,
          onFinished: (s) => reported = s,
        ),
      ),
    );
    expect(find.text('第 1 个 / 共 2 个'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dictation-speak')));
    expect(spoken, ['清水']);
    // 听音阶段不显示字形。
    expect(find.text('清'), findsNothing);

    await _round(t, correct: false); // 清：再看看
    await _round(t, correct: true); // 晴
    expect(find.text('第 3 个 / 共 2 个'), findsNothing);
    await t.tap(find.byKey(const ValueKey('dictation-speak')));
    expect(spoken.last, '清水'); // 末尾重听
    await _round(t, correct: false); // 再选再看看也不再追加

    expect(find.byKey(const ValueKey('dictation-done')), findsOneWidget);
    expect(reported, {'清'});
    expect(find.textContaining('分'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('没有读音资源时喇叭置灰', (t) async {
    await t.pumpWidget(
      MaterialApp(home: DictationPage(cards: [_c('清', '清水')])),
    );
    final b = t.widget<LxIconButton>(
      find.byKey(const ValueKey('dictation-speak')),
    );
    expect(b.onPressed, isNull);
  });
}
