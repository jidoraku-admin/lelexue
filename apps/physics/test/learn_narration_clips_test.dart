import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_speaker.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/narration/device_voice.dart';
import 'package:shared/narration/narration_speaker.dart';
import 'package:shared/narration/packaged_clips.dart';

class _RecordingBackend implements NarrationClipBackend {
  final List<String> played = [];
  @override
  Future<void> play(String assetKey) async => played.add(assetKey);
  @override
  Future<void> stop() async {}
}

class _FakeVoice implements DeviceVoice {
  _FakeVoice({required this.supported});
  @override
  final bool supported;
  final List<String> spoken = [];
  @override
  void speak(
    String text, {
    required String lang,
    required void Function() onStart,
    required void Function(String? code) onError,
  }) {
    spoken.add(text);
    onStart();
  }

  @override
  void stop() {}
}

/// 和 learn_speaker.dart 里的真实喇叭同一套组装，只把播放器和设备朗读换成假的。
class _TestSpeaker implements LearnSpeaker {
  _TestSpeaker(AssetBundle bundle, this.voice) : backend = _RecordingBackend() {
    clips = PackagedNarrationClips(
      bundle: bundle,
      subject: 'physics',
      backend: backend,
    );
    s = NarrationSpeaker(voice: voice, clips: clips);
  }
  final _FakeVoice voice;
  final _RecordingBackend backend;
  late final PackagedNarrationClips clips;
  late final NarrationSpeaker s;
  @override
  bool get supported => s.deviceSupported || clips.hasClips;
  @override
  void speak(String text) => s.speak(text);
  @override
  void stop() => s.stop();
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('没有 $key');
}

// 学页配音接入：页面交给朗读的原文，指纹必须和清单（docs/data/narration/physics-narration.json）一致，
// 否则录好的 mp3 找不到。清单由 scripts/narration/export_narration.py 生成。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('每屏朗读原文的指纹，都在配音清单里（改了旁白要重新导出清单、重录）', () {
    final doc = jsonDecode(
      File('../../docs/data/narration/physics-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final listed = {for (final it in doc['items'] as List) it['fp'] as String};
    final used = <String>{};
    for (var n = 1; n <= 6; n++) {
      for (final l in parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      )) {
        for (final s in l.screens) {
          used.add(narrationFingerprint(learnSpokenText(s)));
        }
      }
    }
    expect(used.difference(listed), isEmpty, reason: '页面有、清单没有');
    expect(listed.difference(used), isEmpty, reason: '清单有、页面没有');
  });

  test('配音清单资源已打包、能按物理资源路径读到；清单里每个文件都存在', () async {
    final b = PhysicsAssetBundle(rootBundle);
    final raw = await b.loadString('assets/narration/physics/manifest.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    for (final f in m.values) {
      expect(
        File('assets/narration/physics/$f').existsSync(),
        isTrue,
        reason: '清单指到不存在的文件 $f',
      );
    }
  });

  test('检查屏的朗读文字只有题干，不含任何选项（选项洗牌后顺序对不上，也不能先念答案）', () {
    var checks = 0;
    for (var n = 1; n <= 6; n++) {
      for (final l in parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      )) {
        for (var i = 0; i < l.screens.length; i++) {
          final s = l.screens[i];
          if (s.type != LearnScreenType.check) continue;
          checks++;
          final t = learnSpokenText(s);
          final i0 = i;
          expect(t, s.check!.stem, reason: '${l.lessonId}#${i + 1}');
          expect(
            t.contains(s.check!.options.join('；')),
            isFalse,
            reason: '${l.lessonId}#${i0 + 1} 朗读文字里带了选项',
          );
        }
      }
    }
    expect(checks, greaterThan(20));
  });

  // 逐课逐屏点喇叭：交给朗读的原文，指纹必须在 manifest.json 里，且播放的正是该文件；
  // 退回设备朗读的屏要列出来（说明页面显示的字和录音原稿对不上）。
  testWidgets('逐课逐屏点喇叭：每屏都播打包配音，没有退回设备朗读的屏', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    final manifest = jsonDecode(
      File('assets/narration/physics/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final fallbacks = <String>[];
    var screens = 0;
    for (var n = 1; n <= 6; n++) {
      for (final lesson in parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      )) {
        final sp = _TestSpeaker(
          PhysicsAssetBundle(rootBundle),
          _FakeVoice(supported: true),
        );
        await t.runAsync(sp.clips.preload);
        await t.pumpWidget(
          MaterialApp(
            home: LearnLessonPage(
              key: ValueKey(lesson.lessonId),
              title: 't',
              lesson: lesson,
              texts: texts,
              speaker: sp,
              simBuilder: (_) => const SizedBox(),
            ),
          ),
        );
        await t.pumpAndSettle();
        for (var i = 0; i < lesson.screens.length; i++) {
          final tag = '${lesson.lessonId}#${i + 1}';
          final fp = narrationFingerprint(learnSpokenText(lesson.screens[i]));
          final before = sp.backend.played.length;
          await t.ensureVisible(find.byKey(const Key('learn-speaker')));
          await t.tap(find.byKey(const Key('learn-speaker')));
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await t.pump();
          screens++;
          if (!manifest.containsKey(fp) ||
              sp.backend.played.length != before + 1 ||
              !sp.backend.played.last.endsWith('/${manifest[fp]}')) {
            fallbacks.add(tag);
          }
          final c = lesson.screens[i].check;
          if (c != null) {
            await t.tap(find.byKey(Key('learn-option-${c.answer}')));
            await t.pump();
          }
          final next = find.byKey(const Key('learn-next'));
          if (next.evaluate().isEmpty) break;
          await t.tap(next);
          await t.pumpAndSettle();
        }
        expect(
          sp.voice.spoken,
          isEmpty,
          reason: '${lesson.lessonId} 有屏退回了设备朗读',
        );
      }
    }
    expect(screens, greaterThan(100));
    expect(fallbacks, isEmpty, reason: '这些屏没播到打包配音：$fallbacks');
  });

  testWidgets('空清单且设备不能朗读：点喇叭出「没声音」提示，不假装在读', (t) async {
    final texts = parseLearnTexts(
      File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
    );
    final lesson = parseLearnChapter(
      File('assets/pep/g8a/learn/ch01.json').readAsStringSync(),
    ).first;
    final sp = _TestSpeaker(_EmptyBundle(), _FakeVoice(supported: false));
    await t.runAsync(sp.clips.preload);
    expect(sp.supported, isFalse);
    await t.pumpWidget(
      MaterialApp(
        home: LearnLessonPage(
          lesson: lesson,
          title: 't',
          texts: texts,
          speaker: sp,
          simBuilder: (_) => const SizedBox(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('learn-speaker')));
    await t.tap(find.byKey(const Key('learn-speaker')));
    await t.pump();
    expect(find.byKey(const Key('learn-speaker-hint')), findsOneWidget);
    expect(sp.backend.played, isEmpty);
    expect(sp.voice.spoken, isEmpty);
  });
}
