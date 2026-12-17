import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// S-14-f：化学 drop/match 数据文件元信息跨单元核对（第一、三至七单元）。
/// 只读 docs/data 与 apps/chemistry/assets/rj/g9a/data，不改化学目录。
Map<String, String> buildFiles() {
  final m = <String, String>{};
  for (var u = 3; u <= 7; u++) {
    for (final g in ['drop', 'match']) {
      m['../../docs/data/chemistry-u$u-$g.json'] = g;
    }
  }
  m['../../apps/chemistry/assets/rj/g9a/data/unit1_drop.json'] = 'drop';
  m['../../apps/chemistry/assets/rj/g9a/data/unit1_drop_level2.json'] = 'drop';
  m['../../apps/chemistry/assets/rj/g9a/data/unit1_match.json'] = 'match';
  return m;
}

void main() {
  group('化学 drop/match 元信息', () {
    buildFiles().forEach((path, game) {
      test(path.split('/').last, () {
        final j = jsonDecode(File(path).readAsStringSync()) as Map;
        expect(j['game'], game);
        expect(j['reviewStatus'], 'pending-human-review');
        expect(j['level'], inInclusiveRange(1, 3));
        expect('${j['source']}'.contains('原创'), isTrue);
        expect('${j['source']}'.contains('不引用教材原文'), isTrue);
        final kp = j['knowledgePointId'] as String;
        expect(RegExp(r'^chemistry\.g9\.v1\.u\d\d\.k\d{3}$').hasMatch(kp),
            isTrue,
            reason: kp);
        // 知识点所属单元须与文件所属单元一致。
        final m = RegExp(r'(?:chemistry-u(\d)-|unit(\d)_)').firstMatch(path)!;
        final unit = int.parse(m.group(1) ?? m.group(2)!);
        expect(kp.contains('.u${unit.toString().padLeft(2, '0')}.'), isTrue,
            reason: '$path -> $kp');
      });
    });
  });
}
