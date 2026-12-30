# 教材版本数据层契约 v1（S-54-a，共通-154）

> 负责：共通对话（#3293，泳道 issue #3530）。依据：决定 0082 第 9～15 条（真人 2026-12-17：以后还要开发其他出版社版本，只换数据就能换版本、换册）。
> 状态：设计稿，交审核泳道（S-43-68）。五科核查行 MA-48、CH-68、PH-IN-20、C-IN-17 以本契约第 5 节为口径；英语迁移 EN-T-259/EN-T-273 按本契约组织数据。
> 范围：只定义数据组织、hub 与学科的交接、检查口径与检查脚本。不改任何学科代码，不迁移现有数据（迁移由各科另排）。

## 1. 数据组织：版本 → 册 → 单元 → 课

### 1.1 编码

| 层级 | 编码规则 | 例 |
| --- | --- | --- |
| 版本 `edition` | 小写字母数字，2～12 位，`^[a-z][a-z0-9]{1,11}$`（`rj` 是本表自己的例子） | `pep`（人教版 PEP）、`rj`（人教版）、`jt`（精通版） |
| 册 `volume` | `g<年级><a\|b>`，a 上册、b 下册；初高中同样用年级数（初一 `g7`、高一 `g10`） | `g3a`、`g7b`、`g10a` |
| 单元 `unit` | `u<两位序号>`，同一册内唯一，序号只表示顺序 | `u01` |
| 课 `lesson` | `l<两位序号>`，同一单元内唯一 | `l01` |

- 编码是稳定标识，写进学习记录与进度；显示名（"人教版（PEP）""三年级上册""Making friends"）只在数据里，随数据变化，不当标识用。
- 一册的数据换版本时，`edition` 与 `volume` 不同，单元与课的编码按新版本重新编号，不与旧版本互相引用。

### 1.2 目录约定

每个学科 `apps/<学科>/assets/` 下：

```text
assets/
  editions.json                       # 版本总表（1.3）
  <edition>/<volume>/
    catalog.json                      # 本册目录：单元与课（1.4）
    words.json                        # 词表（学科没有则不放）
    patterns.json                     # 句型 / 公式 / 句式（学科没有则不放）
    knowledge.json                    # 知识点
    questions/<unit>.json             # 题目（题目模型见 question-model.md，题库按学科独立存储，0022）
    learn/<unit>.json                 # 学习讲解（先学后练，0081）
    story/<unit>.json                 # 故事与知识点动画脚本
    audio/audio_index.json            # 音频清单；音频文件放同目录 audio/
    art/art_index.json                # 插画清单；图片放同目录 art/
```

- 以上除 `editions.json` 与 `catalog.json` 外都是可选文件，是否存在由 `catalog.json` 的 `files` 声明；代码只读声明的文件，不猜路径。
- 文件名可按学科扩展（如物理的 `experiments/`），但必须放在 `<edition>/<volume>/` 下，并在 `catalog.json` 里声明。
- 跨册共用的东西（通用音效、角色、UI 图）放 `assets/common/`，不放进任何册目录。
- pubspec 里对 `assets/<edition>/<volume>/` 逐层声明；新增版本或册时只改 pubspec 的资源目录列表与数据，不改 `lib/`。
- Web 子路径下资源仍须走 Flutter 资源系统或相对路径（hub-contract 6.1、6.2），不使用以 `/` 开头的绝对路径。

### 1.3 `assets/editions.json`

```json
{
  "schema": 1,
  "subject": "english",
  "defaultEdition": "pep",
  "defaultVolume": "g3a",
  "editions": [
    {
      "code": "pep",
      "name": "人教版（PEP）",
      "grades": [
        {
          "grade": 3,
          "name": "三年级",
          "stage": "primary",
          "volumes": [
            { "code": "g3a", "name": "上册", "catalog": "pep/g3a/catalog.json", "status": "published" }
          ]
        }
      ]
    }
  ]
}
```

- `status`：`published`（可选）、`draft`（数据未齐，hub 不展示）。hub 只展示 `published`。
- `stage` 取 `Stage` 的 wireName（primary / junior / senior 等，与 hub-contract 8.2 一致）。
- `defaultEdition` + `defaultVolume` 必须指向一个 `published` 的册；它是第一次进入科目、且没有记忆时的落点（现状：人教版当前册）。
- `catalog` 路径相对 `assets/`。

### 1.4 `<edition>/<volume>/catalog.json`

```json
{
  "schema": 1,
  "edition": "pep",
  "volume": "g3a",
  "units": [
    {
      "code": "u01",
      "title": "Making friends",
      "lessons": [
        {
          "code": "l01",
          "title": "Let's talk",
          "files": { "learn": "learn/u01.json", "questions": "questions/u01.json" }
        }
      ]
    }
  ],
  "files": {
    "words": "words.json",
    "patterns": "patterns.json",
    "knowledge": "knowledge.json",
    "audio": "audio/audio_index.json",
    "art": "art/art_index.json"
  }
}
```

- `edition`、`volume` 必须与所在路径一致（检查脚本核对）。
- `title` 是显示名，来源按 0003/0012：课本目录与词表可完整使用（R-13），课本原文不入产品。
- 课下的 `files` 覆盖册级 `files` 中的同名键；省略的键沿用册级。
- 所有 `files` 值是相对本册目录的路径，必须存在。

## 2. 导航与 hub 交接

导航路径（0082 第 13 条）：选科目 → 选版本 → 选年级 → 选册 → 选单元 → 选课 → 进入学习。

### 2.1 分工

| 层 | 负责 | 数据来源 |
| --- | --- | --- |
| 科目 | hub | `registry.dart` |
| 版本、年级、册 | hub（S-52-c 实现） | 各科 `assets/editions.json`，hub 通过学科入口包读取，不硬编码选项 |
| 单元、课 | 学科（沿用现有页面，按目录展示） | `catalog.json` |
| 进入学习 | 学科 | `catalog.json` 的 `files` |

### 2.2 hub → 学科入口

在 `StagedSubjectEntryBuilder`（hub-contract 8.2）上新增两个**可选**命名参数，缺省行为不变，不破坏现有入口签名：

```dart
Widget Function({
  required UserId userId,
  required SubjectCode subject,
  required VoidCallback onExit,
  Stage? stage,
  String? Function()? sessionToken,
  String? edition,   // 缺省 null = 该科 editions.json 的 defaultEdition
  String? volume,    // 缺省 null = 该科 defaultVolume
})
```

- 学科入口对未知或未 `published` 的 `edition`/`volume`：回落到默认册，不报错、不白屏。
- 学科提供读取目录的入口函数 `loadEditions()`（读 `editions.json`），由 hub 调用生成选项；学科不负责渲染前四层。
- 学科自己的页头可显示"当前册"并提供"改选"回调（`onChangeVolume`，由 S-52-c 补充定义），不自行维护选择状态。

### 2.3 记忆与跳过规则（0082 第 14 条，中事，已由总监决定）

1. 版本、年级、册选一次后记住：键为 `(userId, subject)` → `{edition, grade, volume}`。本地存储；登录后随进度同步（progress-store.md，S-52-c 实现时按其接口登记，本契约不新增服务端接口）。
2. 再次进入科目：有记忆且该册仍为 `published` 时，直达该册单元页；否则回落到默认册。
3. 某一层只有一个选项时自动跳过（现状每科只有一册：进科目即到单元页）。
4. 页头任何时候可改选；改选后进入新册，旧册进度保留（学习记录带 `edition`、`volume`，见第 4 节）。
5. 「今日小任务」一键直达当天的课，不走逐层选择（daily-task.md）；任务里携带 `edition`、`volume`、`unit`、`lesson` 编码。
6. 「进课到开始学习不超过 2 次点击」（0081）：有记忆时从科目页到开始学习：点科目 → 点课，共 2 次。

## 3. 英语迁移作为第一次验证（0082 第 11 条）

- EN-T-259 / EN-T-273 按本契约把精通版与 PEP 三上都放进 `assets/<edition>/g3a/`。验证标准：只把 `editions.json` 的默认指向与数据目录换掉，`lib/` 不改动即可从 PEP 切回另一版本。
- 迁移中凡要改代码才能换内容处，一律抽成数据；在 EN-T-273 里记录。

## 4. 学习记录与进度

- 进度、掌握度、错题记录里的内容标识用 `(edition, volume, unit, lesson, itemId)`，不用显示名与序号位置。
- 知识点 ID 现有格式（如 `english.g3.v1.u01.k001`）不强制改写；换版本后新数据按 `<subject>.<edition>.<volume>.<unit>.k<序号>` 起新 ID，旧 ID 随旧册保留。
- 成长一页（growth-page.md）按知识点 ID 汇总，换版本不影响旧册记录的展示。

## 5. 检查口径（供五科核查行使用，第 ③ 条）

核查对象：`apps/<学科>/lib/**/*.dart` 的字符串字面量、枚举、分支，以及 `apps/<学科>/test/**` 里写死的数据。以下视为"写死"，须抽到数据文件：

| 编号 | 口径 | 例 |
| --- | --- | --- |
| H1 | 按单元号写死资源路径或文件名 | `'assets/data/unit1.json'`、`'unit$n.json'` |
| H2 | 写死版本码 | `'pep'`、`'jt'`、`"rj"` |
| H3 | 写死册码 | `'g3a'`、`"g7b"` |
| H4 | 写死单元显示名或课本内容（Unit 编号、单元标题、课题、词、句型） | `'Unit 1'`、`'Greetings'` |
| H5 | 写死出版社、年级册别显示名 | `'人教版'`、`'三年级上册'` |
| H6 | 按单元号或册别的 `switch`/`if` 分支 | `if (unit == 3) …` |
| H7 | 测试里写死课本数据且并非从数据文件读取 | 测试内联词表 |

H1～H5 由检查脚本机读；H6、H7 需人工在核查报告里列出。

核查报告每项写明：位置（文件:行）、口径编号、应抽成哪个数据文件（对应第 1.2 节的哪一个）、改动量（小：改常量；中：改一个模块；大：改多个模块或数据结构）。

允许的例外：`assets/<edition>/<volume>/` 之外的通用 UI 文案、与课本无关的玩法名称、测试里构造的最小假数据（需注释说明）。

## 6. 契约检查脚本

`scripts/web/check_edition_contract.py`（只依赖 Python 3 标准库，不需要 Flutter）：

```text
python3 scripts/web/check_edition_contract.py [仓库根] [--strict]
```

1. **数据检查**（有 `editions.json` 的学科）：编码格式；`defaultEdition/defaultVolume` 指向 `published` 册；`catalog` 路径存在；`catalog.json` 里 `edition`、`volume` 与路径一致；单元、课编码唯一；`files` 引用的文件都存在。
2. **代码检查**（所有学科 `lib/`）：按第 5 节 H1～H5 扫描，输出 `文件:行 口径 摘录`。
3. 没有 `editions.json` 的学科标为"未迁移"。默认模式只报告、退出码 0；`--strict` 时数据检查有错或代码检查有命中、或有"未迁移"学科，退出码 1（等各科迁移完成后接入 CI）。
4. 测试：`scripts/web/test_check_edition_contract.py`，用临时目录构造合格册、缺文件册、路径不一致册与写死代码，覆盖上述各项。

## 7. 后续行

- S-52-c：hub 按版本、年级、册导航，读 `editions.json`，实现第 2 节（依赖本契约与 S-43-65）。
- 五科核查行：MA-48、CH-68、PH-IN-20、C-IN-17 按第 5 节出报告；英语 EN-T-259 / EN-T-273 按本契约迁移。
- 各科把现有数据迁入 `<edition>/<volume>/` 的修复行由总监按核查报告另排。
