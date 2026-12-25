import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/read_along_score_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/read_along/read_along.dart';

/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
class _Eng implements ReadAlongEngine {
  @override
  bool get runsOnDevice => true;
  @override
  Future<bool> isOfflineReady() async => true;
  @override
  Future<String> listenOnce({required Duration timeout}) async => '';
}

class _Consent implements ReadAlongConsentSource {
  bool granted = false;
  @override
  Future<bool> hasGuardianConsent() async => granted;
}

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('整句跟读：未授权显示「请家长授权」，家长授权后可开始打分', (t) async {
    final consent = _Consent();
    final svc = ReadAlongService(engine: _Eng(), consent: consent);
    await t.pumpWidget(
      MaterialApp(
        home: ReadAlongScorePage(
          assetPath: 'assets/data/pep/unit1.json',
          service: svc,
          onGuardianAuthorize: () async {
            consent.granted = true;
            return true;
          },
        ),
      ),
    );
    final auth = find.byKey(const Key('ras-authorize'));
    for (var i = 0; i < 40 && auth.evaluate().isEmpty; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(auth, findsOneWidget);
    expect(find.byKey(const Key('ras-record')), findsNothing);
    await t.tap(auth);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('ras-record')), findsOneWidget);
    expect(auth, findsNothing);
  });
}
