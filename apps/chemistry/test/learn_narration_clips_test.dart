import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_assets.dart';
import 'package:shared/narration/packaged_clips.dart';

// 学页配音接入：清单资源已打包，清单里每个文件都存在；清单可以先留空（找不到录音就退回设备朗读）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('配音清单资源已打包、能按化学资源路径读到；清单里每个文件都存在', () async {
    final b = ChemistryAssetBundle(rootBundle);
    final raw = await b.loadString('assets/narration/chemistry/manifest.json');
    final m = jsonDecode(raw) as Map<String, dynamic>;
    for (final f in m.values) {
      expect(
        File('assets/narration/chemistry/$f').existsSync(),
        isTrue,
        reason: '清单指到不存在的文件 $f',
      );
    }
  });

  test('念法清单：每条指纹都在配音清单文档里', () {
    final doc = jsonDecode(
      File('../../docs/data/narration/chemistry-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final listed = {for (final it in doc['items'] as List) it['fp'] as String};
    final spoken = jsonDecode(
      File('assets/narration/chemistry/spoken.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(spoken, isNotEmpty);
    expect(listed.containsAll(spoken.keys), isTrue);
  });

  test('清单为空：找不到录音返回 false，设备朗读接手并念「念法」', () async {
    final played = <String>[];
    final clips = PackagedNarrationClips(
      bundle: ChemistryAssetBundle(rootBundle),
      subject: 'chemistry',
      backend: _FakeBackend(played),
    );
    await clips.preload();
    expect(await clips.play('不存在的一句话'), isFalse);
    expect(played, isEmpty);
    final doc = jsonDecode(
      File('../../docs/data/narration/chemistry-narration.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final it = (doc['items'] as List).firstWhere(
      (i) => i['spoken'] != i['text'],
    ) as Map<String, dynamic>;
    expect(clips.spoken(it['text'] as String), it['spoken']);
    expect(narrationFingerprint(it['text'] as String), it['fp']);
  });
}

class _FakeBackend implements NarrationClipBackend {
  _FakeBackend(this.played);
  final List<String> played;
  @override
  Future<void> play(String assetKey) async => played.add(assetKey);
  @override
  Future<void> stop() async {}
}
