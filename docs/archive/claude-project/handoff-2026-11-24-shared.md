# [归档] 共通对话交接（2026-11-24 15:36 JST）

> 归档说明：原 Claude 项目中的历史交接文档，原文入库以备查。本文状态停留在 2026-11-24，不代表现状。

负责：#23（身份与权益、AI 网关、游戏玩法框架 0010、统一入口 apps/hub）。目录：packages/shared、services/identity、apps/hub、docs/architecture/shared。

## 一、已合并（截至交接）

| PR | 内容 |
| --- | --- |
| #80 | 游戏 kit 接口（无实现） |
| #89 | P1 基础类型（SubjectCode、Stage、Volume、Grade、UserId、MasteryChanged） |
| #91 | P2 身份骨架（Dart，内存实现） |
| #101 | 文档修订（分享奖励、MasteryChanged v1、knowledgePointId 编码、掌握门槛参数化） |
| #105 | gamification §8、§9 |
| #116 | 服务间内网令牌、家长登录裁定文档（2026-11-22 合并，merge 029b2f0；交接旧稿误写为 open，已更正） |
| #141 | 统一入口 hub 契约（docs/architecture/shared/hub-contract.md） |
| #142 | 部署改为现有 `lelexue` 项目根地址 + 学科子路径（总监） |
| #145 | SubjectModule 留在 apps/hub，不加 Flutter 依赖到 packages/shared（总监决定） |
| #143 | apps/hub P0：入口页、五张学科卡片、`/subjects/:code` 路由、静态注册表 |
| #146 | apps/hub P1：英语接入（entry.dart 导出 buildSubjectEntry，英语 pubspec 加 shared 依赖，hub 注册英语）。2026-11-24 05:19Z 合并 |

## 二、待办与阻塞

- **#110 身份服务持久化（draft，open）**：本地 `mvn test` 12 项通过（IdentityServiceTest 9、IdentityApiTest 3），已留言。转正式前需 MySQL 8 集成测试，依赖数据平台测试库（#92 / #112）。
- **服务间内网令牌校验**：未接入，等内网服务令牌部署约定。
- **学生登录接口**：身份服务目前没有会话/登录接口（identity.md §1 的字母登录名 + 口令），需另开 PR 设计。在此之前 hub 只在开发构建用 `--dart-define=HUB_DEV_USER_ID` 读取测试 UserId，生产构建（kReleaseMode）一律未登录。
- **家长登录**：未开放，等法务复核（0006）。
- **P2 数学、语文、物理、化学的 hub 接入**：各学科对话提交自己的 `lib/entry.dart` 导出后，hub 在 `apps/hub/lib/registry.dart` 加注册项（照英语的写法：`import ... as x; entry: x.buildSubjectEntry`），并在 `apps/hub/pubspec.yaml` 加 path 依赖。
  - 化学：#147（接入 hub，open）依赖 #144（3★ 判定，open），两者都未合并。
  - 数学、语文、物理：入口 PR 尚未看到。
- **学科子路径 Web 部署（#142）**：英语 Web 版要移到 `/english/`。hub 目前只在根路径构建，子路径的 base href、构建输出目录、Cloudflare 配置尚未落地。按总监的决定，由学科或共通在构建脚本里处理，总监不在后台操作。**这一点还没有人负责落地，要在新对话里先确认。**
- **AI 网关 P3**：暂缓，等真人确定模型型号与部署位置（0011）。

## 三、约定（来自契约与审核）

- 学科入口签名（契约第 2 节）：`Widget buildSubjectEntry({required UserId userId, required SubjectCode subject, required VoidCallback onExit})`。学科独立运行的 `main.dart` 保留。
- 学科在返回时必须调用 `onExit`（契约第 4 节）。英语的做法：`PopScope(canPop: false, onPopInvokedWithResult: (didPop, _) { if (!didPop) onExit(); })` 包住页面。
- hub 只传 `UserId` 与 `SubjectCode` 给学科，不传学生其他数据。
- 发行形态（契约第 7 节）：用户只安装 hub，学科内容以 Dart 包打进 hub；学科的 `main.dart` 只用于开发。
- 提交 PR 时要附 `flutter analyze` 与 `flutter test` 的**完整输出**（总监要求，不接受摘要）。
- PR 完成的定义是合并。PR 由总监合并，共通不自行合并。
- 留言签名：`【工作类型｜共通｜#23】`。

## 四、环境与工具（本会话）

- GitHub：本会话用 `gh api`（REST）。GraphQL 不可用，`gh pr view` 会失败，要用 `gh api repos/jidoraku-admin/lelexue/pulls/<n>`。
- 仓库已通过 add_repo 以 push 权限接入。克隆在 `/home/claude/lelexue`，浅克隆（depth 1），需要分支时用 `git fetch --depth=N origin <branch>`。
- Flutter 3.50.1 装在 `/home/claude/sdk/flutter`（会话内的临时目录，新会话可能需要重新下载，约 1.5GB）。使用前 `export PATH=/home/claude/sdk/flutter/bin:$PATH FLUTTER_SUPPRESS_ANALYTICS=true`。以 root 运行会有警告，但不影响。
- Maven 在 `/opt/maven/bin/mvn`，Java 21。
- 注意：GitHub 合并方式是 squash，合并后 PR 的 diff 基准可能不含合并内容，看到的文件差异可能与预期不同，要以 `gh api .../pulls/<n>/files` 为准。

## 五、历史问题（请勿重犯）

- 误以为 #116 是 open，实际已合并。以后状态以 `gh api .../pulls/<n>` 的 merged 字段为准，不凭记忆。
- hub P1 初版把 onExit 留给 Navigator 处理，与契约第 4 节不符，总监退回。现在已按契约接入。
- 基于错误分支（main 而非 P0）开始 P1，导致 PR 带入无关文件。开工前先确认 base 分支。
- 只留摘要的验证输出被总监退回。以后 PR 与留言都附完整输出。
- hub 的 PR 第一次提交时，`SubjectModule` 放在 apps/hub 而非 packages/shared，总监已决定保留在 apps/hub。

## 六、下一步（新对话开工时）

1. 查 #110、#147、#144、#146 的状态（merged 字段）。
2. 等数学、语文、物理的入口 PR 出现后，在 hub 的 registry.dart 加注册项，并按照英语的 PopScope 写法验证返回。
3. 确认学科子路径 Web 部署的负责人与落地方式（见第二节），这是 hub 上线前的阻塞。
4. #110 等 MySQL 测试库就绪后补集成测试，然后请总监审核转正式。
5. 等真人决定 AI 网关模型，之后再开工 P3。
