import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

class _Host extends StatefulWidget {
  const _Host({required this.cardHeight, required this.feedbackHeight, this.tight = false});
  final double cardHeight;
  final double feedbackHeight;
  final bool tight;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool answered = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: PracticeCardLayout(
                  tight: widget.tight && answered,
                  card: (h) => SizedBox(
                    height: widget.cardHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: const [
                        SizedBox(key: Key('opt-wrong'), height: 48, width: 200),
                        SizedBox(key: Key('opt-right'), height: 48, width: 200),
                      ],
                    ),
                  ),
                  feedback: answered
                      ? SizedBox(key: const Key('fb'), height: widget.feedbackHeight)
                      : null,
                ),
              ),
              TextButton(
                key: const Key('answer'),
                onPressed: () => setState(() => answered = true),
                child: const Text('答'),
              ),
            ],
          ),
        ),
      );
}

void main() {
  testWidgets('宽屏 1905×840：答完后整张反馈卡在一屏内', (t) async {
    _size(t, 1905, 840);
    await t.pumpWidget(const _Host(cardHeight: 600, feedbackHeight: 260));
    await t.tap(find.byKey(const Key('answer')));
    await t.pumpAndSettle();
    final fb = t.getRect(find.byKey(const Key('fb')));
    expect(fb.bottom, lessThanOrEqualTo(840));
    expect(fb.top, greaterThanOrEqualTo(0));
  });

  testWidgets('手机 360×640：答完后选项（✗/✓）在反馈卡上方可见', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(const _Host(cardHeight: 420, feedbackHeight: 250, tight: true));
    await t.tap(find.byKey(const Key('answer')));
    await t.pumpAndSettle();
    final wrong = t.getRect(find.byKey(const Key('opt-wrong')));
    final right = t.getRect(find.byKey(const Key('opt-right')));
    final fb = t.getRect(find.byKey(const Key('fb')));
    expect(wrong.top, greaterThanOrEqualTo(0));
    expect(right.bottom, lessThanOrEqualTo(fb.top + 0.5));
    expect(wrong.bottom, lessThanOrEqualTo(fb.top + 0.5));
  });

  testWidgets('手机 360×640：没到 1★ 的结算，「还要再练」整条在固定按钮上方可见', (t) async {
    _size(t, 360, 640);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const SizedBox(height: 56),
            Expanded(
              child: SettlementLayout(
                firstTryCorrect: 0,
                total: 1,
                rewardText: '还要再练：既有乘除又有加减',
                learned: const [],
                onReplay: () {},
              ),
            ),
          ],
        ),
      ),
    ));
    await t.pumpAndSettle();
    final chip = t.getRect(find.text('还要再练：既有乘除又有加减'));
    expect(chip.top, greaterThanOrEqualTo(56));
    expect(chip.bottom, lessThanOrEqualTo(640 - 60));
  });
}
