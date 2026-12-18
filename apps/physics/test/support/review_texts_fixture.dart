import 'dart:io';

import 'package:lelexue_physics/review/review_texts.dart';

/// 测试用复习界面文案：直接读数据文件，与线上同源。
ReviewTexts reviewTextsFixture() => parseReviewTexts(
  File('assets/pep/g8a/data/review-ui.json').readAsStringSync(),
);
