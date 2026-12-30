// 成长页「学会了」的默认来源：四科各自的本机进度（英语走服务端掌握度记录，不在这里）。
import 'package:lelexue_chemistry/learned_overview.dart'
    show ChemistryLearnedProvider;
import 'package:lelexue_chinese/learned_overview.dart' show ChineseLearnedProvider;
import 'package:lelexue_math/learned_overview.dart' show MathLearnedProvider;
import 'package:lelexue_physics/learned_overview.dart'
    show PhysicsLearnedProvider;
import 'package:shared/growth/learned_overview.dart';

/// [userId] 是当前登录孩子的本机用户编号；没登录时返回空列表。
List<LearnedOverviewProvider> defaultLearnedProviders(String? userId) {
  if (userId == null || userId.isEmpty) return const [];
  return [
    MathLearnedProvider(userId: userId),
    ChineseLearnedProvider(userId: userId),
    PhysicsLearnedProvider(userId: userId),
    ChemistryLearnedProvider(userId: userId),
  ];
}
