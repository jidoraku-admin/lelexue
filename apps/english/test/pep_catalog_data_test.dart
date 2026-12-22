import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-261：PEP 三上目录、词表、句型汇总数据校验（决定 0082）。
void main() {
  Map<String, dynamic> load(String p) =>
      jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
  final vocab = load('../../docs/data/english-pep-g3a-vocab.json');
  final sents = load('../../docs/data/english-pep-g3a-sentences.json');

  test('汇总与单元数据一致，六个单元齐全', () {
    final vu = vocab['units'] as Map<String, dynamic>;
    final su = sents['units'] as Map<String, dynamic>;
    expect(vocab['edition'], 'pep');
    expect(vocab['volume'], 'g3a');
    expect(vu.length, 6);
    expect(su.keys.toList(), vu.keys.toList());
    for (var i = 1; i <= 6; i++) {
      final u = load('assets/data/pep/unit$i.json');
      final key = u['unit'] as String;
      final words =
          (u['words'] as List).map((e) => (e as Map)['en']).toList();
      expect((vu[key] as List).map((e) => (e as Map)['en']).toList(), words);
      expect(su[key], u['sentences']);
      expect(words, isNotEmpty);
    }
  });

  test('词条有释义，状态为已核对（EN-T-327）', () {
    (vocab['units'] as Map<String, dynamic>).forEach((_, list) {
      for (final w in list as List) {
        expect(((w as Map)['zh'] as String).trim(), isNotEmpty);
      }
    });
    expect(vocab['status'], contains('已核对'));
  });

  test('来源记录与目录核对文件存在且声明页码偏移已核实（EN-T-278）', () {
    expect(File('../../docs/data/english-pep-g3a-catalog-check.md')
        .existsSync(), isTrue);
    final rec =
        File('../../docs/source-texts/english-pep-g3a-source-record.md')
            .readAsStringSync();
    expect(rec, contains('已核实（EN-T-278）'));
    expect(rec, contains('课本页 = PDF 页 − 5'));
  });

  test('知识点每单元非空，编码唯一且单元号一致', () {
    final kp = load('../../docs/data/english-pep-g3a-knowledge-points.json');
    final u = kp['units'] as Map<String, dynamic>;
    expect(u.keys.toList(), (sents['units'] as Map).keys.toList());
    final ids = <String>{};
    u.forEach((k, list) {
      final n = int.parse(k.split(' ').last).toString().padLeft(2, '0');
      expect(list, isNotEmpty);
      for (final e in list as List) {
        final id = (e as Map)['id'] as String;
        expect(id, contains('.u$n.'));
        expect(ids.add(id), isTrue);
      }
    });
  });

  test('附录词头与词表一致，五方面汇总覆盖六个单元', () {
    final ap = load('../../docs/data/english-pep-g3a-appendix-vocab.json');
    final heads = (ap['headwords'] as List).cast<String>();
    final all = <String>{};
    (vocab['units'] as Map<String, dynamic>).forEach((_, list) {
      for (final w in list as List) {
        all.add(((w as Map)['en'] as String).trim().toLowerCase());
      }
    });
    expect(heads.toSet(), all);
    expect(heads.length, all.length);
    expect(ap['status'], contains('not_checked'));
    final fa = load('../../docs/data/english-pep-g3a-five-aspects.json');
    final a = fa['aspects'] as Map<String, dynamic>;
    for (final key in ['1_单词', '3_句型', '4_知识点']) {
      expect((a[key] as Map).length, 6);
    }
    expect(fa['status'], contains('not_checked'));
  });
}
