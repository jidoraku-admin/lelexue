// 化学学科配置。复习间隔为学科参数，可由后台配置下发（#25 决定）。
// 测试环境默认 24 小时，使 3★ 迁移关可计星（S-45-z 第二轮实测 C-IN-8）；后台下发后以下发值为准。
const Duration chemistryReviewInterval = Duration(hours: 24);
