import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/read_along/read_along_consent.dart';

/// EN-T-374 / EN-T-400：整句跟读结算页 golden（决定 0094）——逐句读完到统一结算页后截图，
/// 图里有乐乐、星级、学到的句子、再来一组。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
class _Eng implements ReadAlongEngine {
  _Eng(this.say);
  final String Function() say;
  @override
  bool get runsOnDevice => true;
  @override
  Future<bool> isOfflineReady() async => true;
  @override
  Future<String> listenOnce({required Duration timeout}) async => say();
}

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('整句跟读：读完到结算页并截图', (t) async {
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 900);
    final uid = UserId('u1');
    final consent = InMemoryReadAlongConsent()
      ..grant(uid, actor: ReadAlongActor.guardian);
    late String sentence;
    final svc = ReadAlongService(
      engine: _Eng(() => sentence),
      consent: consent.sourceFor(uid),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ReadAlongScorePage(
          assetPath: 'assets/data/pep/unit1.json',
          service: svc,
        ),
      ),
    );
    final rec = find.byKey(const Key('ras-record'));
    for (var i = 0; i < 40 && rec.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(rec, findsOneWidget);
    final result = find.byKey(const ValueKey('read-along-score-result'));
    for (var n = 0; n < 30 && result.evaluate().isEmpty; n++) {
      sentence = t.widget<Text>(find.byKey(const Key('ras-sentence'))).data!;
      await t.tap(find.byKey(const Key('ras-record')));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    }
    expect(result, findsOneWidget, reason: '没有到结算页');
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/read_along_score_result.png'),
    );
  });
}
