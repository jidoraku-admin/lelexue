import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/pour_sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _dir = 'assets/rj/g9a/data';

List<PourLevel> _extra() => parsePourLevels(
  File('$_dir/chemistry_pour_sort_u4_7.json').readAsStringSync(),
);

Set<String> _keys(String file, String listKey) => {
  for (final q
      in (jsonDecode(File('$_dir/$file').readAsStringSync()) as Map)[listKey]
          as List)
    '${(q as Map)['knowledgePointId']}|${q['level'] ?? 1}',
};

void main() {
  test('第四～七单元补充关卡：每关至少 6 个物品，id 与主文件不重复', () {
    final main = parsePourLevels(
      File('$_dir/chemistry_pour_sort.json').readAsStringSync(),
    );
    final ids = {for (final l in main) l.id};
    for (final l in _extra()) {
      expect(ids.add(l.id), isTrue, reason: '${l.id} 重复');
      expect(l.items.length, greaterThanOrEqualTo(6), reason: l.id);
      expect(l.level, inInclusiveRange(1, 3));
      for (final b in l.bottles) {
        expect(b.name.startsWith('错误：'), isFalse, reason: '${l.id} 瓶名读起来不通顺');
      }
    }
  });

  test('第四～七单元每个出过三选一的知识点和星级都有操作式关卡', () {
    final covered = {
      ..._keys('chemistry_pour_sort.json', 'levels'),
      ..._keys('chemistry_pour_sort_u4_7.json', 'levels'),
      ..._keys('chemistry_fragment_words.json', 'levels'),
      ..._keys('chemistry_triple_match.json', 'levels'),
    };
    final need = <String>{
      ..._keys('chemistry_lesson_questions.json', 'questions'),
    };
    for (var u = 4; u <= 7; u++) {
      final d = jsonDecode(
        File('$_dir/chemistry_unit${u}_questions.json').readAsStringSync(),
      ) as Map;
      for (final s in d['sets'] as List) {
        for (final q in (s as Map)['questions'] as List) {
          need.add('${(q as Map)['knowledgePointId']}|${q['level'] ?? 1}');
        }
      }
    }
    final missing =
        need
            .where(
              (k) => RegExp(r'\.u0[4-7]\.').hasMatch(k) && !covered.contains(k),
            )
            .toList()
          ..sort();
    expect(missing, isEmpty);
  });

  testWidgets('迁移关（3★）倒完不抛错并走到结算页', (t) async {
    final l = _extra().firstWhere((x) => x.level == 3);
    await t.pumpWidget(
      MaterialApp(
        home: PourSortPage(
          scoring: ChemistryScoring(
            userId: UserId('u'),
            reviewInterval: const Duration(days: 3),
          ),
          level: l,
        ),
      ),
    );
    for (final i in l.items) {
      await t.ensureVisible(find.byKey(Key('ps-item-${i.id}')));
      await t.tap(find.byKey(Key('ps-item-${i.id}')));
      await t.pump();
      await t.ensureVisible(find.byKey(Key('ps-bottle-${i.bottleId}')));
      await t.tap(find.byKey(Key('ps-bottle-${i.bottleId}')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
