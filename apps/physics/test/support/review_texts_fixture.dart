import 'dart:io';

import 'package:lelexue_physics/review/review_texts.dart';

/// 复习界面文案（读 data/review-ui.json，测试注入用）。
final testReviewTexts = parseReviewTexts(
  File('assets/pep/g8a/data/review-ui.json').readAsStringSync(),
);
