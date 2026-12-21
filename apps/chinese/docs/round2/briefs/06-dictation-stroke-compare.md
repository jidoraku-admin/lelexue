# 语文-听写笔顺比对（要求页 06）

【开发｜语文｜#4172】保留纸面书写，画面端加「写完对字」（评估 #8，低，原 2.3）。

## 1. 玩法规则与动手怎么学会
- 一句话：听读音，孩子在纸上写；写完点「看笔顺」，**画面按笔顺一笔一笔播放，孩子对照自己的字**，再自评（沿用现有翻卡自评）。
- 一组约 5 分钟：5 个字，随时可停。不判对错、不计星（保持现状）。动手才能学会：纸上动手写，笔顺画面作对照反馈。

## 2. 文件结构与类名
- 复用 `DictationSession(List<String> chars)`、`dictation_page.dart`、学习关笔顺数据（数据来源与许可证说明见 `../stroke-data-license-arphic.md`，本页不新增数据源）。
- 新增 `lib/ui/stroke_compare_view.dart`（`StrokeCompareView`，只播放，不做手写识别）。

## 3. 状态管理
- 播放状态在 Widget 的 State（`AnimationController` 必须 `dispose`）；`DictationSession` 不变。

## 4. 共通组件与题库接口签名
- `LessonScaffold`、`LxButton`、`LxCard`、`Mascot`；字表取自现有听写入口（`dictation_entry_test.dart` 覆盖），无新 itemType。

## 5. 样板游戏
- 样板：现有 `dictation_page.dart`。样板课：第一单元第 1 课；验收：可播放笔顺、可重播、不影响自评与听写完成判定。

## 6. 单元测试要求
- 沿用 `dictation_session_test.dart`、`dictation_page_test.dart`；新增 widget 测试：点「看笔顺」出现播放、dispose 不报错；数据驱动 unit1/unit2。附 analyze/test 输出与 head sha。

## 7. 不累七条（本游戏特有）
- 不拍照、不识别手写、不判错、不计时；随时可停。涉及未成年人，不采集手写图像。

## 8. 改造来源与许可证
- 玩法类型：对照演示。只用既有笔顺数据，不引入开源项目。
