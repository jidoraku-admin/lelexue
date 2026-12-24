import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/read_along/read_along.dart';
import 'package:shared/read_along/read_along_consent.dart';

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
  testWidgets('整句跟读：有本机评分时给鼓励反馈，读像了进入下一句', (t) async {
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
    sentence = t.widget<Text>(find.byKey(const Key('ras-sentence'))).data!;
    await t.tap(rec);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('读得真棒！'), findsOneWidget);
    expect(
      find.byKey(const Key('ras-tenths'), skipOffstage: false),
      findsOneWidget,
    );
  });
}
