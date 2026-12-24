import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/grammar_note.dart';
import 'package:lelexue_english/domain/learn_content.dart';
import 'package:lelexue_english/ui/word_icon.dart';

/// EN-T-288：讲解卡与答错讲解全部读 PEP 单元数据，六个单元都有。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetLearnContentCache);
  final audioGenerated =
      (jsonDecode(
        File('../../docs/data/english-pep-g3a-audio-manifest.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>)['generated'] ==
      true;

  for (var u = 1; u <= 6; u++) {
    test('Unit $u：讲解卡数据与单元数据一致且完整', () {
      final unit = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final content = parseLearnContent(
        File(learnCardsAsset('Unit $u')!).readAsStringSync(),
      );
      final words = [for (final w in unit['words'] as List) w['en'] as String];
      final points = [
        for (final k in unit['knowledgePoints'] as List) k['pattern'] as String,
      ];
      expect(content.vocab.map((c) => c.en).toList(), words);
      for (final c in content.vocab) {
        expect(c.isComplete, isTrue, reason: c.en);
        expect(File(c.imageAsset).existsSync(), isTrue, reason: c.imageAsset);
        // 新词配音由音频工作流补生成；清单 generated=false 期间不查音频文件。
        if (audioGenerated) {
          expect(File(c.audioAsset).existsSync(), isTrue, reason: c.audioAsset);
          expect(
            File(c.slowAudioAsset).existsSync(),
            isTrue,
            reason: c.slowAudioAsset,
          );
        }
      }
      expect(content.sentences.map((s) => s.pattern).toList(), points);
      expect(content.grammar, isNotEmpty);
      expect(unmappedPatterns(content.grammar, content.sentences), isEmpty);
      for (final k in ErrorKind.values) {
        expect(content.errorBank.lookup(k), isNotNull, reason: '$k');
      }
    });

    test('Unit $u：按单元代码读入后可同步取用', () async {
      expect(learnContentForUnit('Unit $u'), isNull);
      final loaded = await loadLearnContent('Unit $u');
      expect(loaded, isNotNull);
      expect(learnContentForUnit('unit$u'), same(loaded));
    });
  }

  test('没有数据文件的单元返回 null，不报错', () async {
    expect(await loadLearnContent('Unit 99'), isNull);
    expect(await loadLearnContent('abc'), isNull);
    expect(learnContentForUnit('Unit 99'), isNull);
  });

  test('配图取自已读入的讲解卡数据', () async {
    expect(wordIllustration('panda'), isNull);
    await loadLearnContent('Unit 3');
    expect(wordIllustration('panda'), 'assets/art/pep/words/panda.svg');
  });
}
