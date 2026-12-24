# 统一结算页（S-73-a）

组件：`packages/shared/lib/widgets/settlement_panel.dart`，`SettlementPanel`。只接收数据，不调用接口。

## 规则
- 星级：`settlementStars(首次答对数, 总题数)`。≥90% 三星，≥60% 两星，≥30% 一星，其余零星；3/6 只得一星。
- 乐乐：三星 `happy`，两星 `cheer`，其余 `think`。
- 按钮：下一步（文案可改）、再玩一组、回到课；回调为空则不显示。
- 奖励提示：`rewardText` 由各科传入（新得古籍、经验），为空则不显示。
- 不显示内部编号或字样。

## 示例
```dart
SettlementPanel(
  firstTryCorrect: 5,
  total: 6,
  rewardText: '获得古籍《论语》',
  onNext: goNextUnit,
  onReplay: playAgain,
  onBackToLesson: backToLesson,
)
```
运行效果见 `test/widgets/settlement_panel_test.dart`。

## 各科接入
各科在自己的 PR 里替换现有结算页，需求登记在 #4255。
