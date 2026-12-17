# 统一入口 apps/hub 契约（草案 v0.1）

> 负责：共通对话（#23）。依据：项目总监 #23 需求（2026-11-24 04:21 UTC）与 #1 统一入口裁定。
> 状态：草案，待项目总监审核后定稿。定稿前学科不接入。

## 1. 入口页结构

- 路由：`/`（入口页）与 `/subjects/:code`（学科入口，`code` 取 `SubjectCode`）。
- 入口页自上而下：
  1. 登录状态条：显示当前学生昵称；未登录时只显示"登录"按钮（第 3 节）。
  2. 学科列表：固定顺序 英语、数学、语文、物理、化学，每个学科一张卡片，含学科名、学科模块提供的进度摘要（可为空）、"进入"按钮。
- "进入"跳转到 `/subjects/:code`，学科模块自带的返回按钮回到 `/`。
- 平台：Flutter，覆盖 Android、iOS、Web，与各学科一致。

## 2. 学科注册方式

- 静态注册，不用远程配置。hub 维护一张列表 `apps/hub/lib/registry.dart`，每项为 `SubjectModule`：`code`（`SubjectCode`）、`displayName`、`entry`（学科入口 Widget 构造函数）、`progressSummary`（可选，返回进度摘要）。
- `SubjectModule` 的定义放在 `apps/hub/lib/registry.dart`，不放在 `packages/shared`。理由：`SubjectModule` 含 Flutter Widget，而 `packages/shared` 为纯 Dart 包，供所有服务与平台共用，不加 Flutter 依赖（总监决定，2026-11-24）。
- 学科入口形态：现有学科是可独立运行的 Flutter app（各自 `main.dart`）。学科在自己的目录新增一个可被引用的入口函数 `buildSubjectEntry`（`lib/entry.dart`，并由包的 `lib/<subject>.dart` 导出），独立运行的 `main.dart` 保留。hub 以 path 依赖引用该包。目录仍按 `docs/ownership.md`，学科只改自己的目录。
- 学科入口签名（最终以 PR 为准）：

```dart
// 学科模块导出的入口，由 hub 调用
Widget buildSubjectEntry({
  required UserId userId,          // 已登录学生的 UserId，hub 传入
  required SubjectCode subject,    // 本学科代码
  required VoidCallback onExit,    // 学科点击返回时调用，hub 负责回到入口页
});
```

## 3. 身份

- hub 只传给学科两项数据：`UserId` 与 `SubjectCode`。学科不接收学生的其他数据，也不接收 hub 的内部状态。
- 当前身份服务（services/identity）已有母账号、学生、席位、权益接口，但没有登录接口。学生登录（字母登录名加口令，见 identity.md §1）需要新增会话接口，本契约不定义其细节，待共通在 #110 之后另开 PR 设计。
- 在登录接口就绪前，hub 只在开发构建中从配置读取一个测试 `UserId`，生产构建禁止使用。
- 家长登录仍按 identity.md §6，法务复核（0006）前不开放。

## 4. 学科模块的最低要求

- 只依赖 `packages/shared` 与自身目录，不依赖 `apps/hub` 的任何内部类型。
- 只接收 `UserId` 与 `SubjectCode`，不读取其他学科的数据。
- 返回时只调用 `onExit`，不直接修改 hub 的路由栈。
- 进度摘要可以为空，不得阻塞入口页渲染。

## 5. 第一版实现计划

| 阶段 | 内容 | 目标 |
| --- | --- | --- |
| P0 | apps/hub 空壳：入口页、五张学科卡片、`/subjects/:code` 路由、`SubjectModule` 定义；开发构建使用测试 UserId | 11-25 可访问的入口页 |
| P1 | 英语作为第一个接入学科：hub 不改英语游戏逻辑，英语只新增入口导出（`buildSubjectEntry`，按第 2 节） | 11-26 |
| P2 | 数学、语文、物理、化学依次接入 | 11-27 首切片合并前完成 |
| P3 | 登录接口就绪后替换测试 UserId | 等身份服务登录接口 PR |

- 每个阶段以 PR 合并为完成。
- 学科的接入 PR 只改本学科目录，并在本契约定稿后提交。

## 6. 部署目标（总监决定，2026-11-24）

- 平台：Cloudflare Pages，沿用现有项目 `lelexue`，不新建项目。
- 根地址 `https://lelexue.pages.dev/` 为 hub 入口页（`apps/hub` 的 Web 构建）。
- 学科 Web 版部署到子路径：英语 `/english/`，数学 `/math/`，语文 `/chinese/`，物理 `/physics/`，化学 `/chemistry/`。子路径由 hub 的学科入口路由使用。
- 构建与发布：`main` 分支的构建发布到上述地址；其他分支自动生成预览地址。
- 正式域名：另定，不在本契约内。
- 与学科的关系：学科 Web 版只在子路径下作为 hub 的一部分访问；正式用户入口为根地址。
- 变更影响：英语 Web 版原先位于根地址，现移至 `/english/`。学科团队需在 P1 之前确认子路径构建（如 base href）正确。
- 项目 `lelexue` 的配置由共通或学科对话在 Cloudflare 或构建脚本中修改，项目总监不在 Cloudflare 后台操作。

### 6.1 Web 构建契约（#142 后续，共通，2026-11-28）

构建入口只有一个：`scripts/web/build_web.sh [输出目录]`，默认输出 `dist/web`。各学科不另写部署脚本。

| 应用 | base href | 输出目录（相对输出根） |
| --- | --- | --- |
| hub（`apps/hub`） | `/` | `.`（根） |
| 英语 / 数学 / 语文 / 物理 / 化学 | `/<code>/`，`code` 取 `SubjectCode.wireName` | `<code>/` |

学科需要满足的条件（由 `scripts/web/check_web_contract.sh` 检查，不需要 Flutter）：

1. `apps/<code>/web/index.html` 存在，并且其中的 base 标签是 `<base href="$FLUTTER_BASE_HREF">`，不写死路径。由构建脚本用 `--base-href` 注入，本地 `flutter run -d chrome` 时为 `/`。
2. 资源（图片、音频、JSON）一律通过 Flutter 资源系统或相对路径加载，不使用以 `/` 开头的绝对路径，否则在子路径下会 404。
3. 学科 Web 版内的路由不假设自己位于根地址。
4. 没有 `web/index.html` 的学科不会构建，不影响其他学科和 hub。
5. 学科以包依赖接入 hub 时，资源（图片、音频、JSON）一律用 `packages/<包名>/` 路径加载（如 `packages/lelexue_math/assets/u1.json`），不直接写 `assets/...`；独立运行与测试时可不带前缀，须经辅助函数统一加前缀。检查脚本 `scripts/web/check_asset_paths.py` 会拒绝把 `assets/` 字面量直接传给 `rootBundle.load*`、`Image.asset`、`AssetImage`（S-47-b）。

重写规则（`_redirects`，由构建脚本生成）：先列已构建的学科 `/<code>/* /<code>/index.html 200`，最后是 hub 回退 `/* /index.html 200`。

Cloudflare Pages 项目 `lelexue` 应按此设置（后台现值未核对，由有权限的一方对齐）：构建命令 `bash scripts/web/build_web.sh dist/web`，发布目录 `dist/web`。试用构建另设环境变量 `HUB_DEV_USER_ID`（profile 模式，只用于预览分支，不用于 `main`）。

英语迁移到 `/english/`：英语的 `web/index.html` 已经使用 `$FLUTTER_BASE_HREF`，满足第 1 条。英语对话只需按第 2、3 条自查，不需要再改构建配置。

## 7. 发行形态

- 用户只安装一个应用：hub。各学科的内容以 Dart 包的形式打进 hub，用户不需要分别下载学科应用。
- 学科的独立运行（各自的 `main.dart`）只用于开发与调试，不向用户单独发行。
- Web 版本的正式入口为 hub 地址（第 6 节）。学科的 Web 地址仅用于开发，不对用户作为入口。

## 8. 学段入口方案（F19，共通，2026-12-01，草案）

> 状态：方案草案，待项目总监审核定稿。定稿前不改代码，学科按现有入口继续开发（#23 总监 2026-11-28 决定）。

### 8.1 问题

同一学科可能有多个学段（英语覆盖小学三年级至高中，0007、#77）。学生进入学科后，需要先选对应学段，再进入册次与单元。学段的选择应放在哪一层，需要统一。

### 8.2 方案

- 学段归属：学段是学生的共享属性，记在身份服务的学生资料中（字段 `stage`，取值 `primary` | `junior` | `senior`，与 README 1.2 一致）。学科不各自保存学段。
- hub 职责：入口页不增加学段选择。学段在学生设置或学生档案中维护，hub 只读取并传给学科。
- 学科职责：学科自行决定某学段下的册次与单元。学科只支持一个学段时，忽略该参数。
- 接口变化（向后兼容，分两步）：
  1. 第一步（现在不做，等身份服务增加学生学段字段后再做）：`buildSubjectEntry` 增加可选参数 `Stage? stage`（枚举为 `packages/shared/lib/core/stage.dart` 的 `Stage`），默认 `null`。`null` 表示学科使用自身的起步学段（0007）。**修正（S-19-a）**：Dart 函数类型下，学科的旧签名不能赋给带 `stage` 的 typedef，直接改 `SubjectEntryBuilder` 会使五科编译失败，「已有学科不改也能编译」不成立。做法：hub 保留 `SubjectEntryBuilder`，新增 `StagedSubjectEntryBuilder` 与 `SubjectModule.stagedEntry`；学科在 S-19-c 导出带 `stage` 的入口后登记 `stagedEntry`，hub 优先使用，无则走旧入口。
  2. 第二步：学科按需读取 `stage`；需要多学段的学科（如英语）在入口内实现学段切换。
- 不在本方案内：学段的覆盖范围变更属于大事（真人确认，README 第 4 节）。本方案只定义承载方式，不改变学段范围。

### 8.3 依赖与排期

- 依赖：身份服务学生资料增加 `stage` 字段（共通，#23，设计后开 PR；当前身份服务未提供该字段）。
- 依赖：`StageCode` 枚举放在 `packages/shared`（共通）。
- 排期：8.2 第一步待总监定稿后，在身份服务字段完成时开工。在此之前，学科维持现有入口，不因本方案等待。

### 8.4 待总监决定

1. 学段放在身份服务的学生资料（推荐），还是放在 hub 的本地配置（不推荐：多设备不一致）。
2. 接口采用可选参数（推荐，兼容现有学科），还是学科各自读取（不推荐：学段规则分散）。

## 9. 学科入口会话令牌与进度上传契约（S-49-a，共通，2026-12-17）

依据：测试环境联调发现后端 D-28（PR #3298、#3301）与 S-48-a（PR #3299）已在 main，前端未跟上；总监 2026-12-17 决定（中事）五科都把学习进度与掌握事件存到服务端。本节是五科令牌行（EN-T-240、MA-45-a、CH-65、PH-IN-13、C-IN-10）与 S-49-b 的共同依据。

### 9.1 入口参数

各学科 `lib/entry.dart` 的 `buildSubjectEntry` 增加一个可选命名参数 `String? Function()? sessionToken`：

- 每次发请求时调用它取当前会话令牌；未登录、已登出或令牌已清除时返回 `null`。学科不得缓存令牌字符串，只持有这个函数。
- 不传（`sessionToken == null`）或函数返回 `null`：学科不发任何服务端请求，只存本地。
- 新增的是可选参数，现有调用方与签名不受影响；hub 改传该参数见 S-49-b（五科都接受后再改）。
- 学科不得把令牌写入本地存储、日志或上报载荷（0077 数据最小化）。

### 9.2 请求头

| 接口 | 请求头 | 依据 |
|---|---|---|
| 数据平台 `/api/data-platform/*`（进度、掌握事件） | `Authorization: Bearer <令牌>` | AuthedJsonReceiver |
| 身份 `/api/identity/accounts/{userId}/*`（minor-state、playtime-config 等） | `X-Lelexue-Session-Token: <令牌>` | identity.md §12 |

两类头不得混用。请求体 `userId` 必须与令牌所属账号一致，否则服务端返回 403。

### 9.3 进度上传

`POST /api/data-platform/progress/sync`，请求体含 `userId`、`unit`、`progress` 三项。

- `unit` 不超过 32 个字符；`progress` 为 JSON 对象，序列化后不超过 8 KB；整个请求体不超过 16 KB。
- 服务端按 `(userId, unit)` 覆盖最新快照，重复上传幂等。
- **unit 加学科前缀，避免五科互相覆盖**：英语沿用现值（如 `Unit 1`，不加前缀，已上传的数据继续有效）；其余四科用 `<前缀>:<本科单元码>`，前缀为 `math`、`chinese`、`physics`、`chemistry`。英语单元码不含冒号，与其余四科不会冲突。拼接后超过 32 个字符时，学科用自身稳定的短码（如 `chemistry:u12`），不得截断造成重名。
- 进度变化后上传；本地存储始终为准，服务端只是备份与跨设备读取。

### 9.4 掌握事件

`POST /api/data-platform/mastery/events`，格式沿用英语（#3035）：`userId`、`subject`、`knowledgePointId`、`level`、`achievedAt`；`eventId` 由数据平台按业务键生成并去重，学科不自造。`subject` 用学科代码 english / math / chinese / physics / chemistry。

### 9.5 服务地址与失败处理

- 服务地址沿用 `--dart-define=LELEXUE_DATA_PLATFORM_BASE_URL`；未配置则不发请求。
- 网络断开、超时、非 2xx：保留本地数据与「待同步」标记，下次启动或回到前台再试。
- 401：令牌失效，不重试，直到 `sessionToken()` 返回的值变化（重新登录或刷新）再试。
- 400、403：属契约错误，不无限重试，记一次本地日志（不含令牌与学生信息）。

### 9.6 检查

`scripts/web/check_hub_entry_contract.sh` 检查五科 `lib/entry.dart` 的 `buildSubjectEntry` 是否声明 `sessionToken`，由 `scripts/web/check_web_contract.sh` 调用。S-49-b 合并前允许未声明的学科存在（只提示不失败）；五科行与 S-49-b 全部完成后，改用 `STRICT=1`，未声明即失败。

## 10. 进度取回（S-53-a，共通，2026-12-17）

依据：测试环境联调发现 PR #3492 部署后五科进度已能上传，但前端不会取回，换设备登录看不到之前进度；总监 2026-12-17 决定（中事）。接口由数据平台 D-29 提供（PR #3534）。本节是五科取回行（EN-T-257、MA-47、CH-67、PH-IN-19、C-IN-16）的共同依据；共通实现见 `packages/shared/lib/progress/progress_pull.dart`。

### 10.1 何时取、取什么

- 学科入口（`buildSubjectEntry`）拿到 `sessionToken()` 非 `null` 且有 `userId` 时，进入学科后调一次 `GET /api/data-platform/progress/snapshots`，请求头 `Authorization: Bearer <令牌>`（9.2）。不带 userId，服务端只按令牌返回本人全部快照 `[{unit, progress, updatedAt}]`。
- 按 9.3 的 unit 口径挑出本科快照：英语为不含冒号的 unit；其余四科按前缀 `math:`、`chinese:`、`physics:`、`chemistry:`，去掉前缀后得到本科单元码。其他科的快照一律丢弃，不落本地。
- 服务地址沿用 `LELEXUE_DATA_PLATFORM_BASE_URL`，未配置不发请求。

### 10.2 合并规则（不清空本地）

对同一单元，本地快照与服务端快照逐字段合并：

| 字段类别 | 规则 |
|---|---|
| 已完成、已解锁、已收集（列表或键集合） | 并集；映射中同键冲突，布尔取「或」，数值取较大值 |
| 星数、最高分、经验、连续天数（数值） | 取较大值 |
| 其余字段 | 取服务端 `updatedAt` 与本地更新时间中较新的一份；本地没有更新时间时视为最旧 |

- 只在服务端有而本地无的单元：整体写入本地。只在本地有的单元：保持不变。
- 合并结果写回本地；合并结果与服务端不同时，才按 9.3 上传一次（避免无谓写入）。
- 各学科只写「本科结构的合并映射」（字段名到上表类别），通用合并由 `mergeProgress` 完成。

### 10.3 失败处理

- 未登录（`sessionToken()` 为 `null`）、断网、超时、非 2xx、响应解析失败：不阻塞进入学科，保留本地进度，下次进入再取。
- 401：不重试，直到 `sessionToken()` 返回的值变化（客户端记住「已失败的令牌」，只比较，不落盘）。
- 取回客户端不记录令牌与进度内容（0077 数据最小化）。

### 10.4 检查

学科取回行须从 `main.dart/entry.dart` 可达；测试用模拟服务端覆盖：新设备空本地取回、本地与服务端各有部分进度、无令牌不发请求、401 不重试直到令牌变化。
