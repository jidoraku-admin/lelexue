import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/question_bank.dart';

// PH-110-d：题库文件加载与判题单测。逐个读取 assets/pep/g8a/data/ch01-*.json（存在多少测多少）。
void main() {
  const loader = QuestionBankLoader();
  final files = Directory('${PhysicsCatalog.current.root}data')
      .listSync()
      .whereType<File>()
      .where((f) => RegExp(r'[/\\]ch01-[^/\\]*\.json$').hasMatch(f.path))
      .toList();

  test('第一章数据文件都能加载，题目 id 全局不重复', () {
    expect(files, isNotEmpty);
    final ids = <String>{};
    for (final f in files) {
      final bank = loader.parse(f.readAsStringSync());
      for (final item in bank.items) {
        expect(ids.add(item.id), isTrue, reason: '${f.path} 重复 ${item.id}');
      }
    }
  });

  test('文字题：标准答案判对，错误读数判错', () {
    for (final f in files) {
      for (final item in loader.parse(f.readAsStringSync()).items) {
        if (item.answerKind != 'text') continue;
        for (final a in item.accepted) {
          expect(item.judgeText(a), isTrue, reason: '${item.id} $a');
        }
        expect(item.judgeText('999 m/s'), isFalse, reason: item.id);
        expect(item.judgeText('abc'), isFalse, reason: item.id);
      }
    }
  });

  test('选择题：正确下标判对，其余判错', () {
    for (final f in files) {
      for (final item in loader.parse(f.readAsStringSync()).items) {
        if (item.answerKind != 'choice') continue;
        for (var i = 0; i < item.options.length; i++) {
          expect(item.judgeChoice(i), i == item.correctIndex, reason: item.id);
        }
      }
    }
  });

  String bank(String item) => '{"bank":"t","items":[$item]}';
  const base = '"id":"x1","itemType":"physics.choice","stem":{"text":"q"},'
      '"explanation":{"text":"e"}';

  test('格式错误指明字段', () {
    expect(() => loader.parse('{"bank":"t","items":[]}'),
        throwsA(isA<LevelFormatException>()));
    expect(
        () => loader.parse(bank('{$base,"options":[{"text":"a"}],'
            '"answer":{"kind":"choice","index":3}}')),
        throwsA(isA<LevelFormatException>()
            .having((e) => e.message, 'message', contains('answer.index'))));
    expect(() => loader.parse(bank('{$base,"answer":{"kind":"voice"}}')),
        throwsA(isA<LevelFormatException>()));
  });

  test('P3 答案与路程数据不一致时拒绝加载', () {
    const p3 = '"id":"x2","itemType":"physics.motion_classify",'
        '"stem":{"text":"q"},"explanation":{"text":"e"},'
        '"options":[{"text":"匀速"},{"text":"变速"}],'
        '"params":{"cumulativeM":[0,2,5,9]},';
    expect(
        () => loader.parse(bank('{$p3"answer":{"kind":"choice","index":0}}')),
        throwsA(isA<LevelFormatException>()));
    expect(
        loader.parse(bank('{$p3"answer":{"kind":"choice","index":1}}')).items,
        hasLength(1));
  });

  test('误调用判题方法会报错', () {
    final items = [
      for (final f in files) ...loader.parse(f.readAsStringSync()).items,
    ];
    final text = items.firstWhere((i) => i.answerKind == 'text');
    expect(() => text.judgeChoice(0), throwsStateError);
  });
}
