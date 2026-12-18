import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/choose_page.dart';
import 'package:lelexue_english/ui/dialogue_page.dart';
import 'package:lelexue_english/ui/listen_choose_page.dart';
import 'package:lelexue_english/ui/passage_page.dart';
import 'package:lelexue_english/ui/question_router.dart';
import 'package:lelexue_english/ui/transform_page.dart';

String _bank(String type) =>
    File('assets/data/pep/question_bank/unit1_$type.json').readAsStringSync();

void main() {
  test('五类题型都已注册，并路由到对应页面', () {
    const types = <String, Type>{
      'choose': ChoosePage,
      'listen_choose': ListenChoosePage,
      'complete_dialogue': DialoguePage,
      'transform': TransformPage,
      'judge_passage': PassagePage,
    };
    expect(questionRoutes.keys.toSet(), types.keys.toSet());
    for (final e in types.entries) {
      final w = buildQuestionPage(e.key, _bank(e.key));
      expect(w.runtimeType, e.value, reason: e.key);
    }
  });

  test('未注册题型返回 null', () {
    expect(buildQuestionPage('unknown', '{}'), isNull);
  });
}
