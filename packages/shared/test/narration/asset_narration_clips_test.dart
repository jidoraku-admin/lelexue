import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/narration/asset_narration_clips.dart';
import 'package:shared/narration/narration_fingerprint.dart';

class _Player implements NarrationClipPlayer {
  final played = <String>[];
  bool ok = true;
  @override
  Future<bool> play(String assetKey) async {
    played.add(assetKey);
    return ok;
  }

  @override
  Future<void> stop() async {}
  final preloaded = <String>[];
  @override
  Future<void> preload(String ref) async => preloaded.add(ref);
}

void main() {
  test('指纹固定样例（与 scripts/narration/export_narration.py 一致）', () {
    expect(narrationFingerprint('36−12 等于多少'), 'df0ff9cc969d10e7');
    expect(narrationFingerprint('a'), isNot(narrationFingerprint('b')));
    expect(narrationFingerprint('甲'), hasLength(16));
  });

  test('清单里有指纹：播放对应文件；文字改了一个字：不播，退回设备朗读', () async {
    final fp = narrationFingerprint('视视围着盒子走了一圈');
    final player = _Player();
    final c = AssetNarrationClips(
      subject: 'math',
      player: player,
      loadString: (k) async => k == 'assets/narration/math/manifest.json'
          ? jsonEncode({fp: 'a1.mp3'})
          : throw Exception('no $k'),
    );
    expect(await c.play('视视围着盒子走了一圈'), isTrue);
    expect(player.played, ['assets/narration/math/a1.mp3']);
    expect(c.hasClip('视视围着盒子走了一圈'), isTrue);
    expect(await c.play('视视围着盒子走了两圈'), isFalse);
    expect(player.played, hasLength(1));
  });

  test('放进 hub 后资源在 packages/ 前缀下：按前缀顺序找清单并带上前缀播放', () async {
    final fp = narrationFingerprint('一句话');
    final player = _Player();
    final c = AssetNarrationClips(
      subject: 'physics',
      prefixes: const ['', 'packages/lelexue_physics/'],
      player: player,
      loadString: (k) async => k == 'packages/lelexue_physics/assets/narration/physics/manifest.json'
          ? jsonEncode({fp: 'b2.mp3'})
          : throw Exception('no $k'),
    );
    expect(await c.play('一句话'), isTrue);
    expect(player.played.single, 'packages/lelexue_physics/assets/narration/physics/b2.mp3');
  });

  test('还没有清单：返回 false，不抛错', () async {
    final c = AssetNarrationClips(
      subject: 'chemistry',
      player: _Player(),
      loadString: (k) async => throw Exception('no $k'),
    );
    expect(await c.play('任何文字'), isFalse);
  });

  test('文件放不出来（播放器返回 false）：返回 false', () async {
    final fp = narrationFingerprint('x');
    final p = _Player()..ok = false;
    final c = AssetNarrationClips(
      subject: 'math',
      player: p,
      loadString: (k) async => jsonEncode({fp: 'c.mp3'}),
    );
    expect(await c.play('x'), isFalse);
  });

  test('先问资源登记没有：没登记的前缀不读（不产生 404 请求）', () async {
    final fp = narrationFingerprint('一句话');
    final loaded = <String>[];
    final c = AssetNarrationClips(
      subject: 'math',
      prefixes: const ['packages/lelexue_math/', ''],
      player: _Player(),
      exists: (k) async => k == 'assets/narration/math/manifest.json',
      loadString: (k) async {
        loaded.add(k);
        return jsonEncode({fp: 'a.mp3'});
      },
    );
    expect(await c.play('一句话'), isTrue);
    expect(loaded, ['assets/narration/math/manifest.json']);
  });

  test('音频地址可配置：给了地址就从 <地址>/<科目>/<文件> 取，清单仍在包内', () async {
    final fp = narrationFingerprint('一句话');
    final player = _Player();
    final c = AssetNarrationClips(
      subject: 'math',
      baseUrl: 'https://cdn.example/narration/',
      player: player,
      loadString: (k) async => k.endsWith('manifest.json') ? jsonEncode({fp: 'c3.mp3'}) : throw Exception('no'),
    );
    expect(await c.play('一句话'), isTrue);
    expect(player.played.single, 'https://cdn.example/narration/math/c3.mp3');
  });

  test('念法随包：有念法文件时按指纹给出；没有就是 null（读原文）', () async {
    final fp = narrationFingerprint('v = s / t');
    final c = AssetNarrationClips(
      subject: 'physics',
      player: _Player(),
      loadString: (k) async {
        if (k.endsWith('manifest.json')) return jsonEncode({});
        if (k.endsWith('spoken.json')) return jsonEncode({fp: 'v 等于 s 除以 t'});
        throw Exception('no');
      },
    );
    expect(await c.spokenFor('v = s / t'), 'v 等于 s 除以 t');
    expect(await c.spokenFor('别的'), isNull);
  });

  test('预加载：有配音才取，同一条只取一次；没有配音不动作', () async {
    final fp = narrationFingerprint('一句话');
    final player = _Player();
    final c = AssetNarrationClips(
      subject: 'math',
      player: player,
      loadString: (k) async => k.endsWith('manifest.json') ? jsonEncode({fp: 'd4.mp3'}) : throw Exception('no'),
    );
    await c.preload('一句话');
    await c.preload('一句话');
    await c.preload('没有配音的话');
    expect(player.preloaded, ['assets/narration/math/d4.mp3']);
  });
}
