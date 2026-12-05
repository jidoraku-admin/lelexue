import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listening_player.dart';
import 'package:lelexue_english/ui/listen_choose_card.dart';

Widget _card(List<double> rates, List<int> chosen, {ListeningPlayer? player}) =>
    MaterialApp(
      home: Scaffold(
        body: ListenChooseCard(
          player: player ?? ListeningPlayer(),
          options: const ['cat', 'dog'],
          onPlay: rates.add,
          onChoose: chosen.add,
        ),
      ),
    );

void main() {
  testWidgets('默认可播 2 次，用完后按钮禁用', (tester) async {
    final rates = <double>[];
    await tester.pumpWidget(_card(rates, []));
    expect(find.text('播放（还可听 2 次）'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('lc-play')));
      await tester.pump();
    }
    expect(rates.length, 2);
    expect(find.text('播放（还可听 0 次）'), findsOneWidget);
  });

  testWidgets('换语速后播放使用新倍速', (tester) async {
    final rates = <double>[];
    await tester.pumpWidget(_card(rates, []));
    await tester.tap(find.byKey(const Key('lc-speed-slow')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lc-play')));
    expect(rates, [0.7]);
  });

  testWidgets('选项只能选一次并回调索引', (tester) async {
    final chosen = <int>[];
    await tester.pumpWidget(_card([], chosen));
    await tester.tap(find.byKey(const Key('lc-option-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lc-option-0')));
    await tester.pump();
    expect(chosen, [1]);
  });
}
