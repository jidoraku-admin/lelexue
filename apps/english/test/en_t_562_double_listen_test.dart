import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listen_place_adapter.dart';
import 'package:lelexue_english/domain/listen_place_round.dart';

// EN-T-562：听音摆放加双指令——听两句，摆两张牌，两个位置都对才算对；第一题仍是单指令。
void main() {
  final json =
      jsonDecode(File('assets/data/pep/listen_place.json').readAsStringSync())
          as Map<String, dynamic>;

  test('doubled：第一题单指令，之后有双指令，不重复位置', () {
    for (final u in ['unit1', 'unit2', 'unit3']) {
      final items = listenPlaceItemsFromJson(json, u, doubled: true);
      if (items.isEmpty) continue;
      expect(items.first.also, isNull, reason: '$u 第一题热身');
      final pairs = items.where((e) => e.also != null).toList();
      expect(pairs, isNotEmpty, reason: '$u 要有双指令');
      for (final p in pairs) {
        expect(p.slot, isNot(p.also!.slot));
        expect(p.audioIds.length, 2);
        expect(p.targets.length, 2);
      }
    }
  });

  test('双指令：只摆一张不算对，两个位置都对才算', () {
    final items = listenPlaceItemsFromJson(json, 'unit1', doubled: true);
    final pair = items.firstWhere((e) => e.also != null);
    final r = ListenPlaceRound(items: [pair]);
    final ids = [for (final p in r.engine.config.parts) p.id];
    r.engine.place(pair.slot, ids[0]);
    expect(r.submit(), isFalse);
    r.engine.clear();
    r.engine.place(pair.slot, ids[0]);
    r.engine.place(pair.also!.slot, ids[1]);
    expect(r.submit(), isTrue);
    expect(r.learned.length, 2);
  });

  test('双指令摆错 2 次降档：场景只剩两个目标位置加一个别的位置', () {
    final items = listenPlaceItemsFromJson(json, 'unit1', doubled: true);
    final pair = items.firstWhere((e) => e.also != null);
    final r = ListenPlaceRound(items: [pair]);
    for (var k = 0; k < 2; k++) {
      r.engine.clear();
      expect(r.submit(), isFalse);
    }
    expect(r.simplified, isTrue);
    expect(r.engine.config.slots.length, 3);
    final ids = [for (final p in r.engine.config.parts) p.id];
    r.engine.place(pair.slot, ids[0]);
    r.engine.place(pair.also!.slot, ids[1]);
    expect(r.submit(), isTrue);
  });
}
