import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-269：PEP 三上故事开场镜头图（原创 2D 卡通矢量 SVG）。
/// 已画单元随批次扩充；其余单元的镜头图待后续批次。
const _drawnUnits = [2, 3, 4, 5, 6];

void main() {
  final dir = Directory('assets/art/story/pep');

  test('已画单元的每个镜头都有图，且与故事数据的 shot 对应', () {
    for (final u in _drawnUnits) {
      final data = jsonDecode(
        File('assets/data/pep/story_open_u$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final seg in data['segments'] as List) {
        for (final cue in (seg as Map)['cues'] as List) {
          final shot = (cue as Map)['shot'] as String;
          expect(
            File('${dir.path}/$shot.svg').existsSync(),
            isTrue,
            reason: '缺镜头图：$shot',
          );
        }
      }
    }
  });

  test('镜头图符合美术规范：viewBox、体积、无文字、无位图、无外链', () {
    final svgs = dir.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.svg'),
    );
    expect(svgs, isNotEmpty);
    for (final f in svgs) {
      final s = f.readAsStringSync();
      expect(s.startsWith('<svg'), isTrue, reason: f.path);
      expect(s.trimRight().endsWith('</svg>'), isTrue, reason: f.path);
      expect(s.contains('viewBox="0 0 1280 720"'), isTrue, reason: f.path);
      expect(f.lengthSync() <= 150 * 1024, isTrue, reason: f.path);
      expect(s.contains('<text'), isFalse, reason: '${f.path} 图内不放文字');
      expect(s.contains('<image'), isFalse, reason: '${f.path} 不嵌位图');
      expect(s.contains('href='), isFalse, reason: '${f.path} 不用外链');
    }
  });

  test('pubspec 已登记镜头图目录', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('assets/art/story/pep/'),
    );
  });
}
