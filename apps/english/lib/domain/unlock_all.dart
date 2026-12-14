/// 测试环境全部解锁（S-45-z 真人反馈 2026-12-14：测试阶段先不上锁）。
///
/// 构建时传 `--dart-define=LELEXUE_UNLOCK_ALL=true` 打开：各单元首关、单元内关卡、
/// 单元验收入口与验收次数限制都不再拦截。正式版不传，仍按原规则开放。
const englishUnlockAll = bool.fromEnvironment('LELEXUE_UNLOCK_ALL');
