import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

/// CH-85：讲解数据校验（只验数据结构与覆盖，不含课本原文）。
void main() {
  final data = jsonDecode(
    File('$testVolumeDir/chinese-explain-clips.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final clips = (data['clips'] as List).cast<Map<String, dynamic>>();
  final templates = (data['templates'] as List).cast<String>();

  test('每条片段三问齐全、模板在清单内、时长不超 60 秒', () {
    for (final c in clips) {
      final three = c['three'] as Map<String, dynamic>;
      for (final k in ['what', 'why', 'demo']) {
        expect(
          (three[k] as String).trim(),
          isNotEmpty,
          reason: '${c['id']} $k',
        );
      }
      expect(templates, contains(c['template']), reason: '${c['id']}');
      expect((c['clip'] as Map)['maxSeconds'], lessThanOrEqualTo(60));
      expect((c['voiceover'] as List), isNotEmpty);
    }
  });

  test('id 唯一；26 课各一条 A 片，8 单元各一条 C 片，无偏旁 B 片（CH-94）', () {
    final ids = clips.map((c) => c['id']).toList();
    expect(ids.toSet().length, ids.length);
    expect(clips.where((c) => c['kind'] == 'A').length, 26);
    expect(clips.where((c) => c['kind'] == 'C').length, 8);
    expect(clips.where((c) => c['kind'] == 'B'), isEmpty);
    expect(clips.any((c) => (c['id'] as String).contains('.rad.')), false);
  });

  test('8 单元各一条 D 片（课后题要点，CH-103），指向本单元的课', () {
    final ds = clips.where((c) => c['kind'] == 'D').toList();
    expect(ds.length, 8);
    expect(ds.map((c) => c['unit']).toSet().length, 8);
    for (final c in ds) {
      expect((c['lessonIds'] as List), isNotEmpty);
    }
  });

  test('每课有讲解片引用且引用的片段存在', () {
    final ids = clips.map((c) => c['id']).toSet();
    final lessons = (data['lessons'] as List).cast<Map<String, dynamic>>();
    expect(lessons.length, 26);
    for (final l in lessons) {
      for (final id in (l['clips'] as List)) {
        expect(ids, contains(id));
      }
      expect(l.containsKey('radicalDemo'), isFalse); // CH-109：教材无偏旁讲法
    }
  });

  test('人物只用原创角色', () {
    const allowed = {'xiaoya', 'gugu', 'huahuajie', 'daqing-yeye'};
    for (final c in clips) {
      expect(
        allowed.containsAll((c['characters'] as List).cast<String>()),
        true,
      );
    }
  });
}
