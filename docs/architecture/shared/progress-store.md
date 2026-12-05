# 学习进度存取接口规范（S-38-a，共通 v1）

> 负责：共通对话（#23）。WBS：共通-27 / S-38-a，issue #692。
> 依据：决定 0031 第 1 条（学科进度按学科存储；共通只提供 UserId 键与接口规范）。
> 依赖：S-17-a（登录名与 UserId，已合并）。
> 后继：S-38-b（共通实现键与存取接口）、S-38-c（数学 MA-12-a、语文 CH-16、化学 C1-10-b 联调）、S-38-d（验收）。
> 状态：接口规范，待总监审核；本文件不含实现代码。

## 1. 边界

| 事项 | 归属 |
| --- | --- |
| 进度内容（解锁、等级、关卡状态等）的结构与序列化 | 各科（学科内自治，经验、等级规则见 0022） |
| 键的构造规则、存取接口、旧数据迁移约定 | 共通（本文件） |
| 存放位置 | 各科自己的存储（学科独立存储，report-v3 §3）；共通不集中存进度，也不读取学科存储 |
| 学生身份 | 共通身份服务（`UserId`）；学科不保存个人资料 |

## 2. 键规则

`<subject>.<userId>.<scope>`

| 段 | 取值 | 约束 |
| --- | --- | --- |
| `subject` | `SubjectCode.wireName` | 五个学科之一 |
| `userId` | `UserId.value` | 不为空；含 `.` 或空白时按 `%XX` 百分号编码 |
| `scope` | 学科自定，如 `unit1.progress`、`unlock`、`level` | 小写字母、数字、`.`、`_`、`-`；不得为空；不得含 UserId |

- 同一 `UserId` 在不同学科下键互不相同；学科只能访问自己的 `subject` 前缀，不得读取其他学科的键。
- 键中只放 `UserId`，不放昵称、登录名、年龄等个人信息。
- 非法段（空、字符不合规）抛 `ArgumentError`。

## 3. 存取接口

```dart
/// 学科进度存储：底层由各科提供（本地存储或学科服务），共通只定义键与接口。
abstract interface class ProgressStorage {
  /// 读取；不存在返回 null。
  Future<String?> read(ProgressKey key);

  /// 写入（覆盖）。value 为学科自己序列化的 JSON 字符串。
  Future<void> write(ProgressKey key, String value);

  /// 删除该键；键不存在也视为成功。
  Future<void> remove(ProgressKey key);
}

class ProgressKey {
  final SubjectCode subject;
  final UserId userId;
  final String scope;

  /// 校验第 2 节约束，违反抛 ArgumentError。
  ProgressKey({required this.subject, required this.userId, required this.scope});

  /// 序列化为 `<subject>.<userId>.<scope>`。
  String get value;
}
```

规则：

1. **存取只认键**：接口不解释 value；JSON 结构由学科定义，建议带 `version` 字段便于迁移。
2. **按 UserId 隔离**：同一设备上不同学生互不可见；切换账号后读到的只能是当前 `UserId` 的进度。
3. **无 UserId 不存**：生产构建下没有登录的 `UserId` 时不得写入学习进度（与 hub-contract 一致，测试 UserId 仅开发构建）。
4. **读取失败不阻塞学习**：value 损坏或无法解析时，学科按空进度处理，且在用户产生新进度之前不得覆盖原值。
5. **不跨学科、不外传**：进度不发到本学科之外；掌握度上报只走 MasteryChanged 事件（数据平台）。

## 4. 旧数据迁移约定

学科已有未带 UserId 的本地键（如英语 `english.unit1.progress`）按下列规则迁移：

1. 首次以某 `UserId` 登录且该 `UserId` 下新键不存在时，把旧键的值**复制**到新键；复制成功后才允许删除旧键。
2. 一台设备上的旧数据只归属首个登录的 `UserId`：迁移完成后写入标记键 `<subject>.<userId>.migrated`，旧键删除后其他账号无从迁移。
3. 复制失败不删除旧键，下次登录重试。
4. 迁移由各科在接入行（S-38-c 及学科 WBS 对应行）完成；共通在 S-38-b 提供迁移辅助函数，不改学科代码。

## 5. 与其他能力的关系

- 间隔复习调度记录（spaced-review.md §3）的存储使用本接口，`scope` 如 `spaced_review`。
- 登录会话（S-31）负责获得 `UserId`，本接口只接收已确定的 `UserId`。
- 未成年人模式（S-36）不影响键规则。

## 6. 自审（四个维度）

| 维度 | 结论 |
| --- | --- |
| 技术 | 只定义键与存取，值由学科序列化；学科独立存储不变；迁移先复制后删除，失败可重试 |
| 趣味 | 不涉及玩法；进度按账号保存，为后续跨设备同步留出键空间 |
| 故事 | 不涉及；进度在各科故事中的呈现留在学科内 |
| 吸引性 | 同一设备多个学生各自保存进度，不互相覆盖；数据损坏不清空，减少「进度丢失」 |

自审结论：接口规范可交 S-38-b 实现。无新增大事（未新增个人信息、未涉及付费与 AI）；无中事（不改学习路径与游戏机制）。
