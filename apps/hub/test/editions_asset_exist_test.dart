import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/registry.dart';

// S-76-e：hub 注册表里每个 editionsAsset 路径都必须对应真实文件，
// 清单里每个 catalog 也必须存在，避免网页版控制台 404。
void main() {
  test('editionsAsset 指向的文件与其中 catalog 都存在', () {
    final re = RegExp(r'^packages/lelexue_(\w+)/(.+)$');
    final catalogRe = RegExp(r'"catalog"\s*:\s*"([^"]+)"');
    var checked = 0;
    for (final m in subjectRegistry) {
      final asset = m.editionsAsset;
      if (asset == null) continue;
      final match = re.firstMatch(asset);
      expect(match, isNotNull, reason: asset);
      final file = File('../${match!.group(1)}/${match.group(2)}');
      expect(file.existsSync(), isTrue, reason: '${m.displayName}: $asset 不存在');
      checked++;
      final pkgAssets = file.parent.path;
      for (final c in catalogRe.allMatches(file.readAsStringSync())) {
        final rel = c.group(1)!;
        // 物理的 catalog 以 assets/ 开头（相对包根），数学相对 editions.json
        final f = rel.startsWith('assets/')
            ? File('$pkgAssets/../$rel')
            : File('$pkgAssets/$rel');
        expect(f.existsSync(), isTrue, reason: '${m.displayName}: $rel 不存在');
      }
    }
    expect(checked, greaterThan(0));
  });
}
