import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/edition_nav.dart';
import 'package:lelexue_hub/registry.dart';

// 五科都接入选册：每个学科在 hub 登记了带版本与册的入口和 editions.json，
// editions.json 能被 hub 解析、默认册已发布；现在每科只有一册，进科目直达该册、不出选择页。
// 以后任何一科改坏登记或格式，这里会红。
void main() {
  for (final m in subjectRegistry) {
    test('${m.displayName}：登记了带版本册的入口与 editions.json，默认册可直达', () {
      expect(m.volumeEntry, isNotNull, reason: '${m.displayName} 缺 volumeEntry');
      final asset = m.editionsAsset;
      expect(asset, isNotNull, reason: '${m.displayName} 缺 editionsAsset');
      final match = RegExp(r'^packages/lelexue_(\w+)/(.+)$').firstMatch(asset!);
      final file = File('../${match!.group(1)}/${match.group(2)}');
      final catalog = EditionCatalog.parse(jsonDecode(file.readAsStringSync()));
      final def = catalog.defaultChoice;
      expect(def, isNotNull, reason: '${m.displayName} 没有已发布的默认册');
      final volumes = [
        for (final e in catalog.editions)
          for (final g in e.grades) ...g.volumes,
      ];
      expect(volumes.length, greaterThanOrEqualTo(1));
      final landing = landingChoice(
        catalog: catalog,
        memory: InMemoryEditionMemory(),
        userId: 'u1',
        subject: m.code.wireName,
      );
      expect(landing, def);
    });
  }

  // 契约检查：五科 editions.json 与 catalog 合契约、代码里没有写死版本册（--strict）。
  // 没有 python3 的环境跳过；CI 与本机有 python3，改坏任何一科的数据或写死版本都会在这里红。
  test('契约检查脚本 --strict 通过', () {
    final r = Process.runSync(
      'python3',
      ['../../scripts/web/check_edition_contract.py', '--strict'],
    );
    if (r.exitCode == 127) {
      markTestSkipped('没有 python3');
      return;
    }
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });
}
