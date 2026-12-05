# 间隔复习调度接口（S-40-a，共通 v1）

> 负责：共通对话（#23）。WBS：共通-24 / S-40-a，issue #682。
> 依据：决定 0031 第 2 条（判定在数据平台，调度在各科内；共通只定义间隔参数与复习题接口；英语已实现的参数沿用，各科不另立数值）。
> 依赖：S-08（`spaced_review_pass` 指标，gamification §9.1）、D-02（判定已实现），均已完成。
> 后继：S-40-b（共通封装实现）、S-40-c（四科接入）、S-40-d（验收）、D-25。
> 状态：接口定义，待总监审核；本文件只定义接口，不含实现代码。

## 1. 边界

| 事项 | 归属 | 说明 |
| --- | --- | --- |
| 3★ 是否通过（`spaced_review_pass`） | 数据平台 | 只看答题记录（服务端 UTC），不看本文件的调度 |
| 何时复习、复习哪些知识点 | 本文件（共通封装，各科调用） | 客户端本地计算，不影响掌握度判定 |
| 复习题从哪里取 | 各科 | 共通只定义取题回调，不读题库 |
| 间隔数值 | 共通（沿用英语） | 各科不另立数值 |

调度只决定「今天出哪些复习」，不得据此给星级；星级只来自 MasteryChanged。调度的 1、3、7、15 天与 3★ 的 `reviewGapDays` 互相独立，后者由各科规则文件定义。

## 2. 间隔参数（SpacedReviewParams）

数值直接沿用英语 `apps/english/lib/domain/spaced_review.dart`：

| 字段 | 默认值 | 含义 |
| --- | --- | --- |
| `intervalDays` | `[1, 3, 7, 15]` | 首次 2★ 后依次的间隔；到最后一档后保持 |
| `passRate` | `0.8` | 复习正确率达到此值进入下一档，否则回到第 1 档 |
| `strengthenThreshold` | `3` | 累计答错题数达到此值进入强化队列 |
| `dailyCap` | `15` | 每日复习知识点数上限，超出顺延 |

- 约束：`intervalDays` 非空、严格递增、均为正整数；`passRate` 在 (0, 1]；其余为正整数。违反时构造抛 `ArgumentError`。
- 各科只能使用默认参数。需要不同数值须先在 #23 提需求，由总监决定（改变学习路径属中事）。

## 3. 调度记录（ReviewSchedule）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `knowledgePointId` | string | 知识点编码，格式见 question-model §5.1 |
| `dueDay` | 日历日 | 应复习日，只含年月日，不含时区 |
| `intervalIndex` | int | 当前档位，对应 `intervalDays` 下标 |
| `wrongCount` | int | 累计答错题数 |

- JSON 键与英语现有序列化一致：`knowledgePointId`、`dueDay`（`yyyy-MM-dd`）、`intervalIndex`、`wrongCount`；缺省的 `intervalIndex`、`wrongCount` 视为 0。英语已存进度无需迁移。
- 存储位置：各科自己的进度存储（学科独立存储，report-v3 §3）；共通不存调度记录。以 UserId 为键的存取见 S-38。

## 4. 接口

```dart
abstract interface class SpacedReviewScheduler {
  SpacedReviewParams get params;

  /// 知识点首次达到 2★ 后登记；已有记录则返回原记录，不重置。
  ReviewSchedule register({
    required String knowledgePointId,
    required DateTime masteredOn,
    ReviewSchedule? existing,
  });

  /// 完成一次复习后更新。total ≤ 0 或 correct 不在 [0, total] 抛 ArgumentError。
  ReviewSchedule recordReview({
    required ReviewSchedule schedule,
    required int correct,
    required int total,
    required DateTime today,
  });

  /// 今日复习任务：只取已到期；强化队列优先，其次到期日更早的在前，
  /// 同优先级同到期日保持输入顺序；数量不超过 params.dailyCap。
  DailyReviewPlan planDaily({
    required List<ReviewSchedule> schedules,
    required DateTime today,
  });
}

class DailyReviewPlan {
  final List<String> knowledgePointIds; // 今天要复习的知识点
  final int overflow;                   // 因上限顺延的数量
}

/// 复习题接口：各科实现，共通封装只调用。
typedef ReviewQuestionProvider = List<String> Function({
  required String knowledgePointId,
  required Set<String> wrongQuestionIds, // 该知识点下的错题编号
  required int count,                    // 期望题数
});
```

规则：

1. **时间由调用方传入**，实现不得读取系统时钟，便于测试与服务端对账。
2. **只看日历日**：同一天多次调用结果一致；到期判定为 `today` 不早于 `dueDay`。
3. **复习题**（`ReviewQuestionProvider`）：返回题目编号列表，题目须通过题目契约校验（question-model）。有错题时优先错题；没有错题时，按间隔抽取该知识点下题目保持记忆（英语现行做法：约 6 题）。题数与抽取方式属各科实现细节。
4. **复习不改星级**：复习作答照常上报答题记录，由数据平台按 `spaced_review_pass` 判定 3★。
5. 调度记录丢失或损坏时，该知识点按 `register` 重新登记，不阻塞学习。

## 5. 与现有实现的关系

- 英语已实现等价逻辑（`apps/english/lib/domain/spaced_review.dart`）。S-40-b 把它提炼进 `packages/shared`；英语改为调用共通封装，由英语对话在适配 PR 中完成（共通不改 `apps/english`）。
- 物理 PH-113、化学 C1-06 按本接口接入（S-40-c）；数学、语文暂无间隔复习需求，需要时同样调用。

## 6. 自审（四个维度）

| 维度 | 结论 |
| --- | --- |
| 技术 | 判定与调度分离，边界与 0031 第 2 条一致；纯函数接口，无存储与时钟依赖；JSON 与英语兼容，零迁移 |
| 趣味 | 本文件不设计玩法；复习以「到期才出现、每日有上限」控制负担 |
| 故事 | 不涉及；复习在各科故事中的呈现（如英语「遗迹」）留在学科内 |
| 吸引性 | 强化队列与错题优先，先补薄弱点；每日上限避免一次堆积 |

自审结论：接口可交 S-40-b 实现。无新增大事与中事（数值沿用英语，未改学习路径）。
