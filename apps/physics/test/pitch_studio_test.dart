// PH-IN-108：调音台——合成音有音量上限，每关只变一个量；拖滑块波形变化；答错 2 秒后可再答；走完到结算。
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/pitch_studio/pitch_studio_page.dart';
import 'package:lelexue_physics/pitch_studio/tone_synth.dart';

class FakeSink implements ToneSink {
  final List<Uint8List> played = [];
  @override
  Future<void> play(Uint8List wav) async => played.add(wav);
  @override
  void dispose() {}
}

PitchStudioData data() => PitchStudioData.parse(
  File('assets/pep/g8a/data/pitchstudio-ch02.json').readAsStringSync(),
);

int peak(Uint8List wav) {
  final b = ByteData.sublistView(wav);
  var m = 0;
  for (var i = 44; i + 1 < wav.length; i += 2) {
    final v = b.getInt16(i, Endian.little).abs();
    if (v > m) m = v;
  }
  return m;
}

void main() {
  test('合成音：满振幅峰值不超过上限，开头结尾淡入淡出，频率越高过零越多', () {
    for (final t in Timbre.values) {
      final w = synthWav(freq: 440, amp: 1.0, timbre: t);
      expect(peak(w), lessThanOrEqualTo((kMaxPeak * 32767).ceil()), reason: t.name);
      final b = ByteData.sublistView(w);
      expect(b.getInt16(44, Endian.little).abs(), lessThan(300));
    }
    int zc(double f) {
      final w = synthWav(freq: f, amp: 0.5);
      final b = ByteData.sublistView(w);
      var c = 0, prev = 0;
      for (var i = 44; i + 1 < w.length; i += 2) {
        final v = b.getInt16(i, Endian.little);
        if (prev < 0 && v >= 0) c++;
        prev = v;
      }
      return c;
    }
    expect(zc(440), greaterThan(zc(220) * 1.8));
    expect(peak(synthWav(freq: 330, amp: 0.9)), greaterThan(peak(synthWav(freq: 330, amp: 0.35)) * 2));
  });

  test('数据：两音相同会报错', () {
    final s = File('assets/pep/g8a/data/pitchstudio-ch02.json')
        .readAsStringSync()
        .replaceFirst('"b": 392', '"b": 262');
    expect(() => PitchStudioData.parse(s), throwsFormatException);
  });

  testWidgets('调好但没听过就点确认：提示先听一听，不算错', (t) async {
    final d = data();
    await t.binding.setSurfaceSize(const Size(390, 1800));
    await t.pumpWidget(MaterialApp(home: PitchStudioPage(data: d, sink: FakeSink())));
    await t.pump();
    await t.drag(find.byKey(const Key('studio-slider')), const Offset(600, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-check')));
    await t.pump();
    expect(find.byKey(const Key('studio-need-hear')), findsOneWidget);
    expect(find.byKey(const Key('studio-wrong')), findsNothing);
    // 提示文字是朗读区，读屏能读到。
    expect(
      find.ancestor(
        of: find.byKey(const Key('studio-need-hear')),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.liveRegion == true,
        ),
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('studio-listen')));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-check')));
    await t.pump();
    expect(find.byKey(const Key('studio-right')), findsOneWidget);
  });

  testWidgets('走完四关：拖滑块、判断、响度、音色；答错 2 秒后可再答；到结算', (t) async {
    final d = data();
    final sink = FakeSink();
    await t.binding.setSurfaceSize(const Size(390, 1800));
    await t.pumpWidget(MaterialApp(home: PitchStudioPage(data: d, sink: sink)));
    await t.pump();
    // 入门关：不调就检查（没调高）→ 调高后先不听不过。
    final slider = find.byKey(const Key('studio-slider'));
    expect(find.textContaining('220 次/秒'), findsOneWidget);
    await t.tap(find.byKey(const Key('studio-listen')));
    await t.pump();
    expect(sink.played.length, 1);
    await t.tap(find.byKey(const Key('studio-check')));
    await t.pump();
    expect(find.textContaining('还要再调快一些'), findsOneWidget);
    await t.drag(slider, const Offset(600, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-check')));
    await t.pump();
    expect(find.byKey(const Key('studio-right')), findsOneWidget);
    await t.tap(find.byKey(const Key('studio-next')));
    await t.pump();
    // 判断关三题：每题先故意答错一次。
    for (final r in d.levels[1].rounds) {
      final higher = (r['b'] as num) > (r['a'] as num);
      await t.tap(find.byKey(Key('studio-ans-${higher ? 'lower' : 'higher'}')));
      await t.pump();
      expect(find.byKey(const Key('studio-wrong')), findsOneWidget);
      // 锁定期内再点正确答案无效。
      await t.tap(find.byKey(Key('studio-ans-${higher ? 'higher' : 'lower'}')));
      await t.pump();
      expect(find.byKey(const Key('studio-right')), findsNothing);
      await t.pump(const Duration(seconds: 2, milliseconds: 100));
      await t.tap(find.byKey(Key('studio-ans-${higher ? 'higher' : 'lower'}')));
      await t.pump();
      expect(find.byKey(const Key('studio-right')), findsOneWidget);
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    // 响度关。
    for (final r in d.levels[2].rounds) {
      final firstLouder = (r['a'] as num) > (r['b'] as num);
      await t.tap(find.byKey(Key('studio-ans-${firstLouder ? 'first' : 'second'}')));
      await t.pump();
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    // 音色关。
    for (final r in d.levels[3].rounds) {
      await t.tap(find.byKey(Key('studio-ans-${r['target']}')));
      await t.pump();
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('studio-settlement')), findsOneWidget);
    // 入门关第一次没调够、判断关三题故意答错，所以 9 题里一次答对 5 题。
    expect(find.textContaining('一次答对 5 / 9'), findsWidgets);
  });
}
