# 共享内容服务 content：版本化内容包（接口定义 v0.3，S-26-a）

> 负责：共通对话（#23，泳道 issue #2274）。状态：设计稿，交审核泳道定稿后开发（S-26-b 起）。
> 依据：question-bank §5、question-model §4/§6（版本与校验）、决定 0022（题库数据分学科存储）、0075。
> 范围：只定义内容包与清单的契约。不建存储、不改学科题库；组装实现见 S-26-b。

## 1. 目标与边界

- 内容包 = 某学科某单元在某版本下的**题目 + 资源引用 + 清单**，是客户端离线下载和服务端发布的单位。
- 题目内容的权威来源仍是各学科库（0022）。内容服务只**读取已发布（published）题目的快照**来组装，不改题、不存学生数据。
- 内容包不含任何用户信息；下载接口不带 `userId`。
- 一个包只属于一个学科、一个单元；跨学科不合包。

## 2. 标识与版本

```text
PackageId      = "<subject>/<unitRef>"              // 例：english/g3v1-u2
PackageVersion = int                                // 从 1 开始，每次发布新内容递增，不复用
```

- 包版本与题目版本独立：包版本变化 ⇔ 清单中任一 `(itemId, version)` 或资源摘要变化。
- 题目引用一律写 `(itemId, version)`，与 question-model §4 一致，学习记录据此回溯。
- 已发布的包版本**不可修改**（不可变）。修正只能发布新版本。

## 3. 清单 Manifest

```text
Manifest {
  packageId: string
  version: int
  subject: SubjectCode
  stage / grade / volume / unitRef       // 与 question-model §2 同义
  schemaVersion: int                     // 题目模型版本，客户端据此判断能否解析
  createdAt: timestamp
  minClientVersion: string?              // 低于此客户端版本不下载本包
  items: ItemEntry[]                     // 按学科定义的出题顺序，稳定排序
  assets: AssetEntry[]
  prev: int?                             // 上一个包版本，首版为空
  digest: string                         // 对 items 与 assets 规范化 JSON 的 SHA-256
}
ItemEntry  { itemId: string, version: int, path: string, sha256: string }
AssetEntry { assetId: string, kind: audio|image|video|data, bytes: int, sha256: string, path: string }
```

规则：

1. `items` 只含 `status=published` 且有真人审核记录的题（question-bank §3）；`draft`、`pending_review`、`retired` 不得入包。
2. 题干与选项引用的所有资源 ID 必须出现在 `assets` 中，且能解析到存在的文件（对应校验 V11）。缺失则组装失败，不发布。
3. `path` 为包内相对路径，不含 URL；下载地址由内容服务按部署环境拼接。
4. `digest` 与各 `sha256` 由组装端计算，客户端下载后必须逐项校验，不一致则丢弃并保留旧版。

## 4. 接口

```text
Content.getLatest(subject, unitRef) -> Manifest
Content.getManifest(packageId, version) -> Manifest
Content.listVersions(packageId) -> PackageVersionInfo[]       // 版本、发布时间、状态
Content.getItems(packageId, version) -> ItemEntry[]           // 分页
Content.getAsset(packageId, version, assetId) -> AssetRef     // 返回下载引用与 sha256

// 发布侧（仅服务端与运维，学生端不可用）
Content.assemble(subject, unitRef, opts) -> DraftPackage      // 读学科库已发布题，生成待发布包
Content.publish(packageId, version) -> void
Content.rollback(packageId, toVersion, reason) -> void
```

`PackageVersionInfo { version, publishedAt, status: published | withdrawn, note? }`

- `getLatest` 返回当前**生效版本**，该版本来自发布指针，不一定是数值最大的版本（回滚后见第 5 节）。
- 学生端只能调用读接口；`assemble`、`publish`、`rollback` 需服务令牌且记审计（操作人、包、版本、原因）。
- 错误码：`NOT_FOUND`、`NOT_PUBLISHED`、`INTEGRITY_FAILED`、`SCHEMA_UNSUPPORTED`、`UNAUTHORIZED`。

## 5. 发布、版本切换与回滚

- 每个 `packageId` 有一个**发布指针** `current`，指向生效的包版本。`publish` 只移动指针，包文件本身保留。
- `rollback(toVersion)`：指针改回旧版本，被撤回的版本标 `withdrawn`，文件保留以便排查；回滚不产生新版本号。
- 回滚后，下一次 `assemble` 的新版本号仍取历史最大值 + 1，不复用已撤回的版本号。
- 客户端：进入单元时调用 `getLatest`；版本号不同于本地缓存时下载并校验，成功后原子替换；失败保留旧版。服务端回滚到更低版本时客户端同样替换（以 `current` 为准，不比较大小）。
- 题目被 `retire` 后：不立即改已发布包；由 `assemble` 重新组装新版本时剔除，并由运维触发发布。

## 6. 与学科离线包的关系

- 英语现有本地 JSON 离线包（question-bank §6）继续可用；切换到内容包由 S-26-c 逐科接入，不在本行范围。
- 各学科在自己的库内提供“读取已发布题”的只读适配（沿用 QB.search/get 契约），内容服务不直连学科库表。

## 7. 隐私与合规

- 包内容与下载接口不含个人信息、不含学习记录；访问日志只记 `packageId`、版本、时间。
- 来源与版权字段随题目的 Source（question-model §3.4）进入题目数据，不另设字段。
- 未成年人与个人信息条款不在本契约内；上线前的法务复核不因本契约改变。

## 8. 自审（四个维度）

| 维度 | 结论 |
| --- | --- |
| 技术 | 包不可变、发布指针可回滚、摘要可校验；只读已发布题，不改学科存储，与 0022 一致 |
| 趣味 | 不涉及玩法。离线可用、版本切换不丢进度（学习记录引用题目版本） |
| 故事 | 不涉及。故事与剧情资源以资源 ID 进入清单 |
| 吸引性 | 对学科对话：第二单元起“只导数据”即可组装新包（呼应 S-29） |

## 9. 待确认

1. 下载分发方式（对象存储或 CDN）与是否分片：S-26-b 实现前由共通决定（小事）。
2. 各学科“出题顺序”的排序键：由学科在导入数据中提供（学科对话确认）。
