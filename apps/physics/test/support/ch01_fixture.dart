// 测试用：从 assets/data 题库文件读取第一章题目（Dart 常量已在 PH-110-e 删除）。
import 'dart:io';

import 'knowledge_fixture.dart';

import 'package:lelexue_physics/ch01_boss_logic.dart';
import 'package:lelexue_physics/data/ch01_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/first_slice_questions.dart';
import 'package:lelexue_physics/p2_speed_questions.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';

export 'package:lelexue_physics/ch01_boss_logic.dart';
export 'package:lelexue_physics/first_slice_questions.dart';
export 'package:lelexue_physics/p2_speed_questions.dart';
export 'package:lelexue_physics/p3_uniform_questions.dart';
export 'package:lelexue_physics/p4_frame_questions.dart';

QuestionBank loadBank(String file) => const QuestionBankLoader().parse(
  File('assets/pep/g8a/data/$file').readAsStringSync(),
);

final Ch01Questions ch01 = Ch01Questions.fromBanks(
  table: knowledgeTable,
  p1: loadBank('ch01-p1-ruler.json'),
  p2: loadBank('ch01-p2-speed.json'),
  p3: loadBank('ch01-p3-uniform.json'),
  p4: loadBank('ch01-p4-frame.json'),
  boss: loadBank('ch01-boss.json'),
);

List<SliceQuestion> get firstSliceQuestions => ch01.p1;
List<SpeedQuestion> get p2SpeedQuestions => ch01.p2;
List<UniformQuestion> get p3UniformQuestions => ch01.p3;
List<FrameQuestion> get p4FrameQuestions => ch01.p4;
List<BossQuestion> get ch01BossQuestions => ch01.boss;
Map<BossPoint, BossQuestion> get ch01BossReserve => ch01.bossReserve;
Map<String, String> get ch01BossTexts => ch01.bossTexts;

/// P4 页面文案（assets 中的 JSON 原文，供页面测试注入）。
final String p4PageSource = File('assets/pep/g8a/data/ch01_p4_frame_page.json')
    .readAsStringSync();

/// P3 页面文案（assets 中的 JSON 原文，供页面测试注入）。
final String p3PageSource = File(
  'assets/pep/g8a/data/ch01_p3_uniform_page.json',
).readAsStringSync();
