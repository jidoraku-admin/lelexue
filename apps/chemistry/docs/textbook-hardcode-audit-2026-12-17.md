# 化学：写死课本内容核查报告（C-IN-17）

日期：2026-12-17。依据：决定 0082 第 9～12 条；共通 S-54-a 教材版本数据层契约（本核查时契约文件尚未合并，按 WBS 中 S-54-a 的描述核对：目录约定 `assets/<版本>/<册>/…`、版本码、册码）。
范围：`apps/chemistry/lib`、`apps/chemistry/test`、`assets`。本行只核查，不改代码。
现状：化学只有一套教材（人教版九年级上册，数据中记为 `g9.v1`）。已有单元清单 `assets/data/chemistry_units.json` 与课文数据，是良好基础；问题集中在入口、课表与进度页。

## 一、总体结论

| 类别 | 现状 | 判定 |
|---|---|---|
| 单元清单、题组 | 已数据化（`chemistry_units.json`、`unit_manifest.dart`） | 基本合格，只差路径带版本与册 |
| 课表（课名、课号、知识点归属、玩法归属） | 写死在 `lessons.dart` | 必须抽出 |
| 入口玩法挂载 | `entry.dart` 按 `n == 1 && lesson.id == 'u01.l1'` 等分支 | 必须抽出 |
| 各单元实验、搭建、排序加载 | 每单元一个 `unitN_*_loader.dart`，`_loadPlay` 写死 2、3、4、6、7 | 必须抽出 |
| 进度页知识点 | `chemistryKnowledgePoints` 写死 6 项含单元名 | 必须抽出 |
| 知识点 id 前缀 `chemistry.g9.v1.` | 代码与测试多处字面量 | 必须改为由版本、册生成 |
| 资源路径 | `assets/data/…`、`assets/learn/unitNN.json` 无版本、册层 | 需按契约加层 |
| 测试数据 | 45 个测试文件含写死 id、单元名、路径 | 随上述一并改 |

## 二、逐项清单

改动量：小＝半天内，中＝约 1 天，大＝2 天以上。

### A. 课表与课名

- H-01 `lib/content/lessons.dart`：`chemistryLessons` 以 Dart 常量写死 7 个单元的全部课（课号 `u01.l1`、课名「课题1 物质的变化和性质」、知识点、玩法 id 如 `S1-1`、`U2-X2-2-a`、`B2-1`、`S2-1`）。应抽成 `assets/<版本>/<册>/lessons.json`（单元→课→课名、类型、知识点、玩法 id）。改动量：大（含 `lessonsOfUnit`、`lessonOfPlay` 改为读数据）。
- H-02 `lessons.dart` 的 `lessonShortName` 正则 `^(课题|实验活动|跨学科实践活动)\d+`：前缀词是人教版栏目名，其他版本（章、节）会失效。应在数据里直接给 `shortTitle`。改动量：小。
- H-03 `lessons.dart` 的 `lessonUnlocked`（上一课 1★ 开放下一课）：规则通用，只依赖 H-01 的课序，随 H-01 解决。

### B. 入口与玩法挂载（entry.dart）

- H-04 `entry.dart:585、610、623、663、697`：`n == 1 && lesson.id == 'u01.l1'`、`'u01.l2'`、`n == 2 && lesson.id == 'u02.l3'`、`n == 1 && has('u01.k001')`、`n == 2` 等，按单元号与课号写死专用玩法（下落选择、仪器连线、安全、氧气实验）。应由课表数据的 `plays` 声明「玩法类型＋数据文件」，入口按声明挂载。改动量：大。
- H-05 `entry.dart:912` `_u1DropPoint = 'chemistry.g9.v1.u01.k001'`；`entry.dart:985–1010` `_unit2Level2Entries`（4 项，含标题「U2 应用 氧气的收集（2★）」、知识点 id、安全提示）：课本内容写在代码里，注释自称应由清单生成（C2-08）却仍存在。应并入 `chemistry_units.json` 题组的 `safetyNotice`（该字段已有）并删除常量。改动量：中。
- H-06 `entry.dart:943–955` `_loadPlay` 的 `{2,3,4,6,7}`：按单元号调用不同加载函数，新增单元或换版要改代码。应改为清单驱动的统一加载（清单列出各单元的实验、搭建、排序文件）。改动量：中。
- H-07 `entry.dart:358` 提示「第一单元题目加载失败」，`:384`、`:959` 注释与逻辑「复习题只从第一单元题库取」：文案写死单元；复习题池来源应由清单 `review` 标记（已有）决定，去掉对第一单元的特判。改动量：小。
- H-08 `entry.dart:25–55` 导入 `unit2…unit7_experiment_loader`、`unit1_question_loader`、`chemistry_unit1_drop_content` 等按单元命名的文件：随 H-06、H-10 合并后消失。
- H-09 `entry.dart:961` `_unitAnimationSpecs` 与 `slices/unit_animation/unit_animation.dart` 的 `u2OxygenSpec … u7CombustionSpec`：单元动画规格（标题、台词）写在 Dart 常量里。应抽成数据（每单元一个动画规格，动画类型用枚举引用）。改动量：中。

### C. 加载器与资源路径

- H-10 `lib/content/unit1_question_loader.dart:11–24`：常量 `unit1QuestionsAssetPath`、`U1A/U1B/U1A-L2…`、`unit2SetL2`、`unit2Level3Sets` 把题组名与单元绑死。题组名应来自清单。改动量：中。
- H-11 `lib/content/unit2…unit7_experiment_loader.dart`（6 个文件）、`build_loader.dart:7–10、159–171`、`sort_loader.dart:7–8、131`：每单元一个路径常量与一个 `loadUnitN…` 函数，路径为 `assets/data/chemistry_unitN_*.json`。应合成一个按（版本、册、单元）取路径的加载器，路径由清单给出。`lesson_question_loader.dart:9` 同类，并入此项。改动量：大。
- H-12 `lib/learn/learn_data.dart:6、123`：`assets/learn/unit${NN}.json` 由单元号拼接；`learn_data.dart:46–50` 把 `chemistry.g9.v1.` 前缀写死在 `shortId`。应路径加版本、册层，前缀由选定版本册生成。改动量：中。
- H-13 `assets/data/` 与 `assets/learn/` 共 25＋7 个数据文件，文件名含 `unitN`，目录无版本、册层。按契约应迁到 `assets/<版本>/<册>/…`，并更新 `pubspec.yaml` 的 assets 声明（现为 `assets/data/`、`assets/learn/`）。默认仍为人教版当前册，需保留旧路径兼容。改动量：中（主要是搬文件与改引用）。

### D. 知识点、进度与显示

- H-15 `lib/slices/progress_page.dart:133–160` `chemistryKnowledgePoints`：6 个知识点连同「第一单元 走进化学世界」「第二单元 空气和氧气」及知识点标题写死，且只含单元 1、2（单元 3～7 未列）。应由清单与课表数据生成。改动量：中。
- H-16 `lib/content/chemistry_content.dart`（6 道预测题，`knowledgePointId: 'chemistry.g9.v1.u02.k004'`，文件头注释写死 E1～E4）、`chemistry_unit1_drop_content.dart`、`chemistry_unit1_drop_level2_content.dart`、`chemistry_unit1_match_content.dart`、`chemistry_unit2_level2_content.dart`：Dart 常量题。应并入题目 JSON，代码里不留题。改动量：中。
- H-17 知识点 id 前缀 `chemistry.g9.v1.`：`entry.dart:479、912、988–1003`、`learn_data.dart:50`、`lessons.dart:22`、`chemistry_content.dart`。应集中为一个由（科目、版本、册）生成的函数，禁止字面量。改动量：小。注意 `g9` 是年级、`v1` 是数据版本，换出版社或册时是否新增版本码段，需契约确认（见第五节）。
- H-18 `lib/data/platform_sync.dart:30–36`：进度上传 unit 为 `chemistry:uNN`，用正则 `\.u(\d+)\.k\d+$` 从知识点 id 取单元号。换册后单元号会重复（上册第 1 单元与下册第 1 单元），上传键会冲突。应加入版本与册（如 `chemistry:<版本>:<册>:uNN`），需与 `docs/architecture/shared/progress-store.md` 对齐，属跨目录事项，转共通。改动量：中。
- H-19 `lib/content/display_name.dart`：正则 `^[UX]\d+`、`E\d+` 去除内部代号，不含课本内容，但依赖 U1、E1 的命名；题组名数据化、不再带代号后可删除。改动量：小。
- H-20 `lib/slices/u1_*` 下 6 个页面及 `change_animation.dart`、`property_animation.dart`、`heat_tube_animation.dart`、`beaker_fix_animation.dart`、`instrument_use_animation.dart`：目录与类名按单元命名；页面里有「U1 物质变化 讲解」等标题，`learn_page.dart:123、135` 有 `labId == 'u1_safety'` 判断。动画与交互是通用玩法组件，应改为按玩法类型命名，标题由数据提供；`labId` 来自数据，保持字符串引用。改动量：中。
- H-21 `lib/content/chemistry_guide.dart`：氧博士「第二单元负责人」及台词 `unit2OpeningLine`、`unit2ClearedLine`。向导角色与台词应放进单元数据（每单元 `guide` 字段）。改动量：小。
- H-22 `lib/main.dart:12` 注释「首个切片：E1、E3（第二单元）」：仅注释过时，顺手改。改动量：小。
- H-23 `lib/content/recipe_data.dart`、`slices/recipe/`：配方挑战数据写在 Dart 内，按人教版单元选取物质与反应。应并入数据文件。改动量：中。
- H-24 `lib/slices/learn/learn_page.dart:26、148`、`entry.dart:886`：界面文案「本课题要点」「学完本课题要点后开放练习」，「课题」是人教版叫法，其他版本是「节」。应改为通用文案或数据字段。改动量：小。

### E. 测试

- H-25 45 个测试文件含写死数据：`g9.v1` 字面量出现在约 30 个文件（`unit2_level3_test` 6 处、`learn_first_test` 5 处、`content_test`、`unit2_level2_test` 各 4 处等）；另有「第一单元」「课题N」文案、`assets/data/chemistry_unitN…` 路径。数据化后应：id 与路径从清单或测试夹具（现有 `unit1_fixture.dart` 可扩为通用夹具）生成；增加「换一套假版本数据，入口与进度页仍能显示」的契约测试（对应 S-54-a 第④点）。改动量：大。

## 三、已核对、无需改动

`lib/content/unit_gate.dart`（规则通用，只在注释里提第一单元）、`lib/scoring/*`、`lib/config.dart`、`lib/content/unit_manifest.dart`（清单机制本身）、`lib/content/question.dart`、`experiment_models.dart`、选择题通用页。

## 四、建议拆分（交总监排修复行；本行不排）

1. 修复 1（H-17、H-13、H-12）：知识点 id 生成函数、资源路径加版本册层、默认人教版当前册；先做，其余依赖它。约 2 天。
2. 修复 2（H-01、H-02、H-24、H-21、H-15）：课表、课名、向导、进度页知识点数据化。约 2～3 天。
3. 修复 3（H-04、H-05、H-06、H-07、H-09、H-10、H-11）：入口玩法按数据挂载，统一加载器，删除 `unitN_*loader`。约 3 天。
4. 修复 4（H-16、H-23、H-20、H-19、H-22）：Dart 常量题与配方并入 JSON，页面按玩法命名。约 2 天。
5. 修复 5（H-25）：测试夹具通用化与契约测试，随前几行同步，约 2 天。
6. 转共通（H-18）：进度上传键加入版本、册，先在 #3293 提需求。

## 五、与 S-54-a 契约的待确认点

1. 知识点 id 是否保留 `chemistry.g9.v1.` 形式；换册（九上到九下）与换出版社时 `g9`、`v1` 各如何变化。
2. 单元号是否在册内重新计数（决定进度键与 H-18）。
3. 课表（课、知识点、玩法）的 JSON 格式由学科自定，还是契约统一。
