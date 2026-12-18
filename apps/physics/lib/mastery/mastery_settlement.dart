// 物理各关结算：按本关题型判定星级，并给出首次 2★ 的经验提示。
//
// 依据：docs/product/physics.md 第 2.4 节（掌握度门槛沿用 mastery_rules.dart）、
// 第 6.4 节（星级目标）、交接 #5 F9「各关结束页显示 1★/2★ 与首次 2★ 获得的经验」。
// 只做本地判定与展示，不发布掌握度事件；eventId 与去重由数据平台发布时处理。
// 3★ 需要间隔复习通过，待 F10（复习卡与复习关）接入后再判定。

import '../hub_texts.dart';
import 'mastery_rules.dart';

/// 本关题型对应的星级：识别类最高判 1★，应用类判 2★。
enum MasteryKind { recognition, application }

/// 物理学科自定的首次 2★ 经验值（mastery_rules.dart 中 2★ 发放经验）。
const int physicsLevel2Experience = 10;

MasteryRuleDecl _ruleFor(int level) =>
    physicsMasteryRules.firstWhere((r) => r.level == level);

bool _meets(MasteryRuleDecl rule, List<bool> results) {
  final attempts = results.length;
  if (attempts < rule.minAttempts) return false;
  final correct = results.where((r) => r).length;
  return correct / attempts >= rule.minAccuracy;
}

/// 按本关题型返回获得的星级（0、1 或 2）。
int starsEarned({required MasteryKind kind, required List<bool> results}) {
  switch (kind) {
    case MasteryKind.recognition:
      return _meets(_ruleFor(1), results) ? 1 : 0;
    case MasteryKind.application:
      return _meets(_ruleFor(2), results) ? 2 : 0;
  }
}

/// 结算文字：星级，以及达到 2★ 时的经验提示。
///
/// 经验按「首次达到 2★」发放；本地尚无持久化的已得星记录，
/// 因此文字注明「同一知识点仅首次发放」，去重待持久化接入后生效。
String settlementText({
  required MasteryKind kind,
  required List<bool> results,
}) {
  final stars = starsEarned(kind: kind, results: results);
  // 文案读自 hub-ui.json（PH-IN-24）；入口加载前为空串。
  final t = HubTexts.cached;
  if (t == null) return '';
  switch (kind) {
    case MasteryKind.recognition:
      return t[stars >= 1 ? 'settleRecogPass' : 'settleRecogFail'];
    case MasteryKind.application:
      return stars == 2
          ? t.fill('settleAppPass', {'exp': physicsLevel2Experience})
          : t['settleAppFail'];
  }
}
