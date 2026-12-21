# 语文-短文圈句（阅读选择，要求页 05）

【开发｜语文｜#4172】新增模板「短文圈句」，替换 `reading_page.dart` 的 A/B 选择（评估 #7，低，原 2.3）。

## 1. 玩法规则与动手怎么学会
- 一句话：题干给出问题，孩子**在短文里把答案那一句圈出来**（点句），圈对高亮，小芽复述「就是这一句告诉我们……」。
- 一组约 5 分钟：1 篇短文 2–3 题。动手才能学会：从文中找答案句，就是阅读方法「找答案句」本身。

## 2. 文件结构与类名
- 复用 `ReadingData{passage, questions}`、`ReadingQuestion{id, question, options, answerIndex}`、`ReadingSession(data)`、`ReadingOutcome`。
- 新增数据字段（可选，向后兼容）：`answerSentence`（答案句在短文中的句序号）；无该字段的题回退到原选择题页面。
- 新增 `lib/domain/passage_sentences.dart`：`List<String> splitSentences(String passage)`（按 。！？ 切分，保留标点）；`lib/ui/passage_circle_page.dart`。

## 3. 状态管理
- `ReadingSession` 持有进度；Page 的 State 持有已圈句序号；退出不丢已答题。

## 4. 共通组件与题库接口签名
- `LessonScaffold`、`LxCard`、`FeedbackSheet.explain`、`ResultScaffold`、`Mascot`；题库 `pickForSession(items, PickRule(itemType: 'chinese.reading', unit, count, seed))`；`validateQuestion`。

## 5. 样板游戏
- 样板：现有 `reading_page.dart`。样板课：第一单元短文；验收：圈对高亮、圈错提示「再读读问题」、无 `answerSentence` 的题回退。

## 6. 单元测试要求
- `splitSentences` 规则测试（含引号、省略号）；session 判定；数据驱动 unit1/unit2；回退路径测试；沿用 `reading_session_test.dart`、`reading_originality_test.dart`。附 analyze/test 输出与 head sha。

## 7. 不累七条（本游戏特有）
- 短文长度不超过现有；不限次圈选；连错 2 次高亮答案句；完成肯定「你找到了答案在哪」。

## 8. 改造来源与许可证
- 玩法类型：标注式交互。不引入开源项目。
