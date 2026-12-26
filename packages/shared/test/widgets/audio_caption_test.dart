// S-76-a：听力字幕开关与组件。听满两遍前不含原文，之后可看字。
// 更新基准：flutter test --update-goldens test/widgets/audio_caption_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/caption_settings.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _text = 'The cat is under the table.';

/// 模拟玩法：一个「播放」按钮计数，下面挂字幕组件与开关。
class _Harness extends StatefulWidget {
  const _Harness(this.settings);
  final CaptionSettings settings;
  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int played = 0;
  int q = 1;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UiTokens.theme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              TextButton(
                  key: const Key('play'),
                  onPressed: () => setState(() => played++),
                  child: const Text('播放')),
              TextButton(
                  key: const Key('next'),
                  onPressed: () => setState(() {
                        q++;
                        played = 0;
                      }),
                  child: const Text('下一题')),
              AudioCaption(
                  text: _text,
                  playedCount: played,
                  settings: widget.settings,
                  resetKey: q),
              CaptionSwitchTile(settings: widget.settings),
            ]),
          ),
        ),
      );
}

Future<void> _play(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.tap(find.byKey(const Key('play')));
    await tester.pump();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('听满两遍前不显示文字，听满后可看字，再点收起', (tester) async {
    await tester.pumpWidget(_Harness(CaptionSettings()));
    expect(find.text('再听 2 遍后可看字'), findsOneWidget);
    expect(find.text(_text), findsNothing);
    await _play(tester, 1);
    expect(find.text('再听 1 遍后可看字'), findsOneWidget);
    expect(find.byKey(const Key('caption-toggle')), findsNothing);
    expect(find.text(_text), findsNothing);
    await _play(tester, 1);
    expect(find.byKey(const Key('caption-locked')), findsNothing);
    expect(find.text(_text), findsNothing, reason: '听满后也要点了才显示');
    await tester.tap(find.byKey(const Key('caption-toggle')));
    await tester.pump();
    expect(find.text(_text), findsOneWidget);
    await tester.tap(find.byKey(const Key('caption-toggle')));
    await tester.pump();
    expect(find.text(_text), findsNothing);
  });

  testWidgets('换题后字幕收起并重新计数', (tester) async {
    await tester.pumpWidget(_Harness(CaptionSettings()));
    await _play(tester, 2);
    await tester.tap(find.byKey(const Key('caption-toggle')));
    await tester.pump();
    expect(find.text(_text), findsOneWidget);
    await tester.tap(find.byKey(const Key('next')));
    await tester.pump();
    expect(find.text(_text), findsNothing);
    expect(find.text('再听 2 遍后可看字'), findsOneWidget);
  });

  testWidgets('开关关闭：听多少遍都不显示文字，设置存本机', (tester) async {
    final s = CaptionSettings();
    await tester.pumpWidget(_Harness(s));
    await tester.tap(find.byKey(const Key('caption-switch')));
    await tester.pump();
    expect(s.enabled, isFalse);
    await _play(tester, 3);
    expect(find.byKey(const Key('caption-toggle')), findsNothing);
    expect(find.byKey(const Key('caption-locked')), findsNothing);
    expect(find.text(_text), findsNothing);
    final loaded = await CaptionSettings.load();
    expect(loaded.enabled, isFalse);
  });

  test('canReveal 与默认值', () {
    final s = CaptionSettings();
    expect(s.enabled, isTrue);
    expect(s.canReveal(1), isFalse);
    expect(s.canReveal(2), isTrue);
    expect(CaptionSettings(requiredPlays: 0).requiredPlays, 1);
  });

  for (final w in [390, 1280]) {
    testWidgets('golden 字幕 锁定与展开 $w', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_Harness(CaptionSettings()));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/audio_caption_locked_$w.png'));
      await _play(tester, 2);
      await tester.tap(find.byKey(const Key('caption-toggle')));
      await tester.pump();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/audio_caption_shown_$w.png'));
    });
  }
}
