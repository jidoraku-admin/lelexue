import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/caption_settings.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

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
  testWidgets('CH-171：听满两遍前不显示文字，之后可看字（答案字遮成 □）；开关关闭则不出现', (t) async {
    final caps = CaptionSettings();
    await t.pumpWidget(
      MaterialApp(
        home: DictationPage(
          cards: [_c('清', '清水')],
          onSpeak: (_) {},
          captions: caps,
        ),
      ),
    );
    expect(find.text('再听 2 遍后可看字'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dictation-speak')));
    await t.pump();
    expect(find.text('再听 1 遍后可看字'), findsOneWidget);
    expect(find.byKey(const Key('caption-toggle')), findsNothing);
    await t.tap(find.byKey(const ValueKey('dictation-speak')));
    await t.pump();
    await t.tap(find.byKey(const Key('caption-toggle')));
    await t.pump();
    expect(find.text('□水'), findsOneWidget);
    expect(find.text('清水'), findsNothing);
    await expectLater(
      find.byType(DictationPage),
      matchesGoldenFile('goldens/ch171_dictation_caption.png'),
    );
    caps.setEnabled(false); // 同步通知监听者；本机存储在测试里不等待。
    await t.pump();
    expect(find.byKey(const Key('caption-toggle')), findsNothing);
    expect(find.byKey(const Key('caption-locked')), findsNothing);
  });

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
    // 听写按设计不打星：不再用带星级的共通结算页，只写「写对 N 个」和还要再练的字。
    expect(find.byType(SettlementPanel), findsNothing);
    expect(find.text('写对 1 个'), findsOneWidget);
    expect(find.text('还要再练：清'), findsOneWidget);
  });

  testWidgets('听写结算：列出要再练的字，「再练这几个字」只重来这几个', (t) async {
    await t.pumpWidget(
      MaterialApp(home: DictationPage(cards: [_c('清', '清水'), _c('晴', '晴天')])),
    );
    await _round(t, correct: false); // 清
    await _round(t, correct: true); // 晴
    await _round(t, correct: true); // 清 重听（写对）
    expect(find.text('写对 1 个'), findsOneWidget); // 按第一次就写对算
    expect(find.text('还要再练：清'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('dictation-redo-wrong')));
    await t.pump();
    expect(find.text('第 1 个 / 共 1 个'), findsOneWidget);
    await _round(t, correct: true); // 只重练「清」，这次写对
    expect(find.text('写对 1 个'), findsOneWidget);
    expect(find.textContaining('还要再练'), findsNothing);
    await t.tap(find.byKey(const ValueKey('dictation-replay')));
    await t.pump();
    expect(find.text('第 1 个 / 共 2 个'), findsOneWidget); // 整组再写一遍
  });

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets(
      '听写「对」一步 ${size.width.toInt()}×${size.height.toInt()}：写对了/再看看固定在底部、完整可点',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(home: DictationPage(cards: [_c('清', '清水')])),
        );
        await t.tap(find.byKey(const ValueKey('dictation-to-write')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('dictation-written')));
        await t.pump();
        for (final k in ['dictation-right', 'dictation-again']) {
          final r = t.getRect(find.byKey(ValueKey(k)));
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: k);
          expect(r.top, greaterThanOrEqualTo(0), reason: k);
          expect(r.height, greaterThan(30), reason: k);
          // 固定在滚动区外：内容再长也不会把按钮顶出屏幕或压在底栏下。
          expect(
            find.ancestor(
              of: find.byKey(ValueKey(k)),
              matching: find.byType(SingleChildScrollView),
            ),
            findsNothing,
            reason: k,
          );
        }
      },
    );
  }

  testWidgets('CH-213：只给 onSpeakChar 也出喇叭，点一下读出要写的那个字', (t) async {
    final chars = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: DictationPage(
          cards: [_c('清', '清水'), _c('晴', '晴天')],
          onSpeakChar: chars.add,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('dictation-pinyin')), findsNothing);
    await t.tap(find.byKey(const ValueKey('dictation-speak')));
    expect(chars, ['清']);
  });

  testWidgets('CH-136 ④：没有录音时改看拼音写字，仍可走完', (t) async {
    await t.pumpWidget(
      MaterialApp(home: DictationPage(cards: [_c('清', '清水')])),
    );
    expect(find.byKey(const ValueKey('dictation-speak')), findsNothing);
    expect(find.text('p'), findsOneWidget);
    expect(find.text('□水'), findsOneWidget);
    await _round(t, correct: true);
    expect(find.byKey(const ValueKey('dictation-done')), findsOneWidget);
    expect(find.text('写对 1 个'), findsOneWidget);
  });
}
