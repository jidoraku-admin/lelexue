import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/about/about_credits_page.dart';
import 'package:shared/about/attribution.dart';

const _asset = 'assets/about/attributions.json';

Map<String, List<AttributionEntry>> _load() =>
    parseAttributions(File(_asset).readAsStringSync());

void main() {
  test('JSON 解析：必填字段非空、科目均为已知科目', () {
    final data = _load();
    expect(data.keys.toList(), kAttributionSubjects);
    var n = 0;
    for (final e in data.entries) {
      for (final a in e.value) {
        n++;
        expect(a.subject, e.key);
        for (final f in [a.title, a.source, a.license, a.credit]) {
          expect(f.trim(), isNotEmpty);
        }
      }
    }
    expect(n, greaterThanOrEqualTo(7));
  });

  test('缺必填字段会报错', () {
    expect(
      () => parseAttributions('{"语文":[{"title":"x","source":"","license":"l","credit":"c"}]}'),
      throwsFormatException,
    );
    expect(() => parseAttributions('{"生物":[]}'), throwsFormatException);
  });

  test('语文录音条目存在，署名与 #8831 / docs 一致', () {
    final e = _load()['语文']!.singleWhere((a) => a.title.contains('单字读音'));
    expect(e.license, contains('CC BY-SA 4.0'));
    expect(e.credit.split('\n'), containsAll([
      'Audio-CMN (CCBYSA-4.0, 2015), Chen Wang, Yue Tan, Nicolas Vion, Hugo Pierre Lopez.',
      '音节录音：Audio-CMN (CCBYSA-4.0, 2015), Chen Wang, Hugo Pierre Lopez.',
      'hsk 单字/词语录音（轻声「匙」）：Audio-CMN (CCBYSA-4.0, 2015), Yue Tan, Nicolas Vion, Hugo Pierre Lopez.',
    ]));
    expect(e.source, contains('剪前后静音'));
    // docs 里的 README 原文署名（音节录音）须与页面一致。
    final lic = File('../../docs/data/chinese-syllable-voice/LICENSE.md')
        .readAsStringSync();
    expect(lic, contains('Audio-CMN (CCBYSA-4.0, 2015), Chen Wang, Hugo Pierre Lopez.'));
    expect(e.url, 'https://github.com/hugolpz/audio-cmn');
  });

  for (final w in [360.0, 1280.0]) {
    testWidgets('页面 ${w.toInt()} 宽：列出各科、可展开、无 overflow', (tester) async {
      tester.view.physicalSize = Size(w, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: AboutCreditsPage(appVersion: '1.2.3', loader: () async => _load()),
      ));
      await tester.pumpAndSettle();
      expect(find.text('关于 · 版权与致谢'), findsOneWidget);
      expect(find.text('乐乐学'), findsOneWidget);
      expect(find.text('版本 1.2.3'), findsOneWidget);
      for (final s in kAttributionSubjects) {
        await tester.scrollUntilVisible(
          find.byKey(Key('about-subject-$s')), 200,
          scrollable: find.descendant(
              of: find.byKey(const Key('about-list')),
              matching: find.byType(Scrollable)),
        );
        expect(find.byKey(Key('about-subject-$s')), findsOneWidget);
      }
      final tile = find.byKey(const Key('about-entry-语文-单字读音录音（audio-cmn）'));
      await tester.scrollUntilVisible(tile, 200,
          scrollable: find.descendant(
              of: find.byKey(const Key('about-list')),
              matching: find.byType(Scrollable)));
      expect(tester.getSize(tile).height, greaterThanOrEqualTo(44));
      await tester.tap(tile);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('about-credit')));
      expect(find.textContaining('Chen Wang, Hugo Pierre Lopez'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
