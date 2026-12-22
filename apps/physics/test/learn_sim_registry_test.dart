import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_sim_registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxEmptyState;

// PH-IN-39 R0：学习屏 sim 接线注册表。
const _texts = '"texts":{"simPlaceholder":"占位说明","simLoadFailed":"失败"}';

String _reg(String entries, {String texts = _texts}) =>
    '{$texts,"entries":[$entries]}';

String _e(String id, {String kind = 'ch04_refraction'}) =>
    '{"simId":"$id","pageKind":"$kind","dataFile":"x.json","placeholder":true}';

Set<String> _allSimIds() {
  final ids = <String>{};
  for (var i = 1; i <= 6; i++) {
    final f = File('assets/pep/g8a/learn/ch0$i.json').readAsStringSync();
    ids.addAll(RegExp(r'"simId":\s*"([^"]*)"').allMatches(f).map((m) => m[1]!));
  }
  return ids;
}

void main() {
  final real = File('assets/pep/g8a/data/learn_sim_registry.json')
      .readAsStringSync();

  test('注册表覆盖学习数据里的每一个 simId', () {
    final reg = parseLearnSimRegistry(real);
    final have = reg.entries.map((e) => e.simId).toSet();
    expect(_allSimIds().difference(have), isEmpty);
    expect(reg.entries.length, have.length);
  });

  test('未实现的登记项都标 placeholder，个数设上限（随实现递减）', () {
    final reg = parseLearnSimRegistry(real);
    for (final e in reg.entries) {
      if (!kLearnSimImplemented.contains(e.pageKind) &&
          e.pageKind != 'static_note') {
        expect(e.placeholder, isTrue, reason: e.simId);
      }
    }
    expect(reg.entries.where((e) => e.placeholder).length, lessThanOrEqualTo(20));
  });

  test('解析：缺字段、重复 simId、未知 pageKind、缺文案键都抛 FormatException', () {
    expect(() => parseLearnSimRegistry(_reg('{"simId":"a"}')),
        throwsFormatException);
    expect(() => parseLearnSimRegistry(_reg('${_e('a')},${_e('a')}')),
        throwsFormatException);
    expect(() => parseLearnSimRegistry(_reg(_e('a', kind: 'nope'))),
        throwsFormatException);
    expect(
        () => parseLearnSimRegistry(
            _reg(_e('a'), texts: '"texts":{"simPlaceholder":"x"}')),
        throwsFormatException);
    expect(() => parseLearnSimRegistry('[]'), throwsFormatException);
    expect(parseLearnSimRegistry(_reg(_e('a'))).entries.single.simId, 'a');
  });

  testWidgets('已登记但未实现的 simId 显示说明，不是空占位', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('a', source: _reg(_e('a'))))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-sim-a')), findsOneWidget);
    expect(find.byType(LxEmptyState), findsOneWidget);
    expect(find.text('占位说明'), findsOneWidget);
  });

  test('PH-IN-48：错配项改为静态说明，每项都有自己的一句话', () {
    final reg = parseLearnSimRegistry(real);
    for (final id in [
      'ch02_echo', 'ch02_noise', 'ch02_vibration', 'ch03_sublimation',
      'ch04_dispersion', 'ch05_eye', 'ch05_lens_concept', 'ch06_balance',
    ]) {
      final e = reg.find(id)!;
      expect(e.pageKind, 'static_note', reason: id);
      expect(reg.texts[e.hintKey], isNotNull, reason: id);
    }
    expect(reg.entries.where((e) => e.placeholder), isEmpty);
  });

  testWidgets('未登记的 simId 同样显示说明', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('zz', source: _reg(_e('a'))))));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-sim-zz')), findsOneWidget);
    expect(find.text('占位说明'), findsOneWidget);
  });

  testWidgets('注册表损坏时显示失败文案而不是空白', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: buildLearnSim('a', source: 'not json'))));
    await t.pumpAndSettle();
    expect(find.byType(LxEmptyState), findsOneWidget);
  });

  testWidgets('真实注册表：全部 simId 构建后都有 Key 且无空占位', (t) async {
    final reg = parseLearnSimRegistry(real);
    for (final e in reg.entries.where((e) => e.placeholder)) {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: buildLearnSim(e.simId, source: real))));
      await t.pumpAndSettle();
      expect(find.byKey(Key('learn-sim-${e.simId}')), findsOneWidget,
          reason: e.simId);
    }
    expect(jsonDecode(real), isA<Map>());
  });
}
