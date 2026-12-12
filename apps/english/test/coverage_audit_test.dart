import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/coverage_audit.dart';
import 'package:lelexue_english/domain/grammar_note.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

/// v0.16 §6.3 覆盖率审计：Unit 1–4 的每个词汇、句型都要映射到至少一个关卡。
void main() {
  const audit = CoverageAudit();
  final index = jsonDecode(
    File('assets/data/index.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final files = [
    for (final u in index['units'] as List) (u as Map)['file'] as String,
  ];

  test('索引包含 Unit 1–4', () {
    expect(
      files,
      containsAll(['unit1.json', 'unit2.json', 'unit3.json', 'unit4.json']),
    );
  });

  for (final file in files) {
    test('$file 词汇与句型全部映射到关卡', () {
      final source = File('assets/data/$file').readAsStringSync();
      final json = jsonDecode(source) as Map<String, dynamic>;
      expect(json['words'] as List, isNotEmpty, reason: '$file 缺少词汇');
      expect(json['sentences'] as List, isNotEmpty, reason: '$file 缺少句型');

      final report = audit.run(source);
      // 打印审计结果，未覆盖项会列在失败原因里。
      // ignore: avoid_print
      print(report);
      expect(report.uncoveredWords, isEmpty, reason: report.toString());
      expect(report.uncoveredSentences, isEmpty, reason: report.toString());
    });
  }

  test('删掉句型题后，审计列出未覆盖的句型', () {
    final json = jsonDecode(
      File('assets/data/unit2.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    json['sentenceQuestions'] = (json['sentenceQuestions'] as List)
        .where((q) => (q as Map)['id'] != 's2-have')
        .toList();
    final report = audit.run(jsonEncode(json));
    expect(report.isComplete, isFalse);
    // s2-have 同时覆盖 I have a ___. 与 Me too.，删掉后两项都应列出。
    expect(report.uncoveredSentences, ['I have a ___.', 'Me too.']);
    expect(report.uncoveredWords, isEmpty);
  });

  test('新增没有题目的句型或词汇，审计列出该项', () {
    final json = jsonDecode(
      File('assets/data/unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (json['sentences'] as List).add('How are you?');
    final report = audit.run(jsonEncode(json));
    expect(report.uncoveredSentences, ['How are you?']);
  });

  test('填空 ___ 可匹配任意内容，忽略大小写与标点', () {
    final json = jsonDecode(
      File('assets/data/unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    json['sentences'] = ["I'M ___!"];
    expect(audit.run(jsonEncode(json)).isComplete, isTrue);
  });

  test('Unit 1 语法讲解映射的句型全部出现在关卡中（EN-T-017）', () {
    final unit = const UnitLoader().parse(
      File('assets/data/unit1.json').readAsStringSync(),
    );
    expect(audit.uncoveredGrammarPatterns(unit, unit1GrammarNotes), isEmpty);
  });

  for (final e in {
    2: unit2GrammarNotes,
    3: unit3GrammarNotes,
    4: unit4GrammarNotes,
    5: unit5GrammarNotes,
    6: unit6GrammarNotes,
  }.entries) {
    test('Unit ${e.key} 语法讲解映射的句型都是本单元句型且出现在关卡中（EN-T-017）', () {
      final raw = File('assets/data/unit${e.key}.json').readAsStringSync();
      final sentences =
          ((jsonDecode(raw) as Map<String, dynamic>)['sentences'] as List)
              .cast<String>();
      for (final n in e.value) {
        for (final p in n.patterns) {
          expect(sentences, contains(p), reason: '${n.id}: $p');
        }
      }
      final unit = const UnitLoader().parse(raw);
      expect(audit.uncoveredGrammarPatterns(unit, e.value), isEmpty);
    });
  }

  test('语法讲解映射了关卡里没有的句型时，审计列出该句型', () {
    final unit = const UnitLoader().parse(
      File('assets/data/unit1.json').readAsStringSync(),
    );
    final notes = [
      GrammarNote(
        id: 'g-x',
        point: 'p',
        explanation: 'e',
        patterns: ['Zebras eat purple clocks.'],
      ),
    ];
    expect(audit.uncoveredGrammarPatterns(unit, notes), [
      'Zebras eat purple clocks.',
    ]);
  });

  for (final n in [1, 2, 3, 4, 5, 6]) {
    test('Unit $n 每个句型都有听选题朗读（听力映射）', () {
      final json = jsonDecode(
        File('assets/data/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final sentences = (json['sentences'] as List).cast<String>();
      final bank = File('assets/data/question_bank/unit${n}_listen_choose.json')
          .readAsStringSync();
      expect(audit.uncoveredListeningSentences(sentences, [bank]), isEmpty);
      expect(audit.uncoveredListeningSentences(['How are you?'], [bank]), [
        'How are you?',
      ]);
    });
  }

  final audioKeys = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).keys;
  for (final n in [1, 2, 3]) {
    test('Unit $n 每个单词都有跟读示范音（口语映射）', () {
      final json = jsonDecode(
        File('assets/data/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final words = [
        for (final w in json['words'] as List) (w as Map)['en'] as String,
      ];
      expect(audit.wordsWithoutModelAudio(words, audioKeys), isEmpty);
    });
  }

  test('Unit 4 单词跟读示范音缺口清单（待 WBS 9.6 录制，补齐后改为 isEmpty）', () {
    final json =
        jsonDecode(File('assets/data/unit4.json').readAsStringSync())
            as Map<String, dynamic>;
    final words = [
      for (final w in json['words'] as List) (w as Map)['en'] as String,
    ];
    expect(audit.wordsWithoutModelAudio(words, audioKeys), [
      'face', 'hair', 'eye', 'ear', 'nose', 'mouth', 'long', 'short', 'big', //
      'small', 'tall', "let's", 'OK', 'his', 'he', 'or', 'her', 'are',
    ]);
  });

  test('Unit 5 单词跟读示范音缺口清单（待 WBS 9.6 录制，补齐后改为 isEmpty）', () {
    final json =
        jsonDecode(File('assets/data/unit5.json').readAsStringSync())
            as Map<String, dynamic>;
    final words = [
      for (final w in json['words'] as List) (w as Map)['en'] as String,
    ];
    expect(audit.wordsWithoutModelAudio(words, audioKeys), [
      'milk', 'water', 'tea', 'juice', 'cola', 'apple', 'banana', 'orange', //
      'grape', 'lemon', 'drink', 'fruit', 'buy', 'some', 'too', 'tomorrow',
      'like', 'yes', 'no', 'want', 'make', 'say', 'ice cream', 'candy',
      'they', 'bad',
    ]);
  });

  test('Unit 6 单词跟读示范音缺口清单（待 WBS 9.6 录制，补齐后改为 isEmpty）', () {
    final json =
        jsonDecode(File('assets/data/unit6.json').readAsStringSync())
            as Map<String, dynamic>;
    final words = [
      for (final w in json['words'] as List) (w as Map)['en'] as String,
    ];
    expect(audit.wordsWithoutModelAudio(words, audioKeys), [
      'cake', 'bread', 'rice', 'noodle', 'soup', 'egg', 'chicken', 'fish', //
      'tomato', 'potato', 'food', 'but', 'hungry', 'dinner', 'need',
      'vegetable', 'tomatoes with eggs', 'What about ...?',
    ]);
  });

  test('口语映射审计：忽略大小写与标点，缺示范音的单词会被列出', () {
    expect(audit.wordsWithoutModelAudio(['Bye', 'zebra'], ['Bye!', 'Good']), [
      'zebra',
    ]);
  });
}
