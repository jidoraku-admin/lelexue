# 应用内通知：英语 17.3 界面接入说明（S-30-d）

> 负责：共通对话（#23）。依据：决定 0033 第 5 条、0038 第 1 条；英语 WBS EN-T-088（17.3）。
> 上线前须法务复核（未成年人条款）；上线开关以真人 2026-12-03 确认为门，门前不开启。

## 1. 共通已提供

| 能力 | 位置 | 说明 |
| --- | --- | --- |
| 接口与规则常量 | `packages/shared/lib/notification/notification.dart` | `NotificationService`、`decideDelivery`、22:00–08:00、每日 1 条 |
| 内存实现 | `packages/shared/lib/notification/notification_impl.dart` | `InMemoryNotificationService`（第一版；持久化随身份服务排期） |
| 展示组件 | `packages/shared/lib/widgets/notification_list.dart` | `NotificationList(items, onTap)`，只接收数据 |

## 2. 学科侧接入步骤（apps/english，由英语对话完成）

1. 通过构造函数注入 `NotificationService`，学科代码不得自建判定逻辑。
2. 英语 `push_rule.dart`（EN-T-088）的判定须与共通 `decideDelivery` 一致，数值以共通常量为准。
3. 设置开关只在家长界面显示，调用 `setEnabled(..., actor: NotificationActor.guardian)`。学生界面不显示开关，也不得以 `student` 身份开启。
4. 提交通知调用 `submit(userId, title:, body:, now: DateTime.now().toUtc(), utcOffset:)`；对返回的 `DeliveryDecision` 只记录，不向学生展示拒绝原因。
5. 通知列表页使用 `NotificationList`，点击后调用 `markRead`。
6. 第一版不做系统推送；通知文案不得含付费入口（英语 17.4）。

## 3. 验收要点（S-30-e，总监）

- 默认关闭；无家长同意不能开启。
- 22:00–08:00 不送达；每个本地日最多 1 条。
- 学生端无开关。
- 上线开关未经真人确认与法务复核不打开。

## 4. 范围说明

英语界面代码在 `apps/english/`，不属于共通负责范围；本轮共通只交付本接入说明。S-30-d 的界面部分由英语对话按第 2 节完成，故 WBS 状态为「进行中」。
