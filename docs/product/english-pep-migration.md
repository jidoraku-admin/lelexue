# 英语三年级上册：精通版 → PEP 版迁移设计（EN-T-259）

- 签名：【设计｜英语｜#3435】
- 依据：决定 0082（真人 2026-12-17）、0003/0012（原文只作内部核对）、0081（先学后练）、R-13（目录与词表可完整使用）。
- 状态：自审通过，交总监定稿（EN-T-260 审核）。定稿前不动数据与代码。

## 1. 原则
1. **只换数据，不换框架**（0082 第 3 条）：单元地图、先学后练、玩法、奖励、账号与进度同步、离线、分析上报全部沿用，不改规则与数值。
2. **不并存两套**（0082 第 4 条）：精通版数据在清理行（EN-T-273）前保留作回退；新数据写好、测试通过后删除旧数据。
3. **课本原文不入产品**：只记来源与页码；题目、学习要点、故事均自写（R-13、0003/0012）。
4. **数据化**（0082 第 9～11 条）：凡需改代码才能换内容处抽成数据，见第 6 节。

## 2. 单元对照（以 PDF 内页为准，EN-T-261 逐页确认后写入）

| 单元 | 精通版（苗兴伟，旧） | PEP 版（吴欣，新） |
|---|---|---|
| 1 | Greetings | Making friends |
| 2 | School things | Different families |
| 3 | Toys | Our animal friends |
| 4 | Friends | Plants around us |
| 5 | Drinks and fruits | The colourful world |
| 6 | Food | Useful numbers |
| 复习 | Revision 1、2 | 以 PDF 目录为准；有则作复习关，无则沿用现有复习关位置 |

结论：**六个单元主题全部不同，没有可直接沿用的词与句型**。词表、句型、知识点、题目、学习数据、故事、音频、插画全部重做，旧数据只作结构参考。词、句型逐课对照表由 EN-T-261 读 PDF 后生成（重写 `docs/data/english-g3a-catalog-check.md`）。本文件不预填，避免未核对的内容入档。

已知线索：`docs/source-texts/english-g3a-u02-*`、`u03-*` 的 24 页原本就取自 PEP 版（见 catalog-check 第二节），EN-T-261 可作为 PEP 页记录的起点，但文件名与页内容不对应，**页码与文件名须重新核对**。

## 3. 页码偏移
- 精通版：课本页 = PDF 页 − 5（已核）。
- PEP 版 PDF 共 98 页，**偏移尚未核实**。EN-T-261 第一步：抽查封面、目录、每单元首页的页脚页码，写入新的 `docs/source-texts/english-g3a-source-record.md` 第二节，再按该偏移生成页记录。核实前不得假设偏移为 5。
- PDF 本体不入库（位于真人电脑 smartedu_pdfs），需要看原页向真人或总监索取。本轮没有 PDF，所以单元名取自决定 0082，未核对页内容。

## 4. 沿用不变的部分
`apps/english/lib` 全部玩法与领域代码、`assets/legal`、账号与同步、奖励与商店规则、先学后练页面结构、音频与语音生产管线。

## 5. 要改的文件清单

| 范围 | 文件 | 对应行 | 动作 |
|---|---|---|---|
| 目录/词表/句型 | `docs/data/english-g3a-vocab.json`、`-sentences.json`、`-knowledge-points.json`、`-appendix-vocab.json`、`-five-aspects.json`、`-catalog-check.md`、`-quiz.json`、`-u1-entry/`、`-u2-entry/`（tsv） | EN-T-261 | 重做 |
| 来源记录 | `docs/source-texts/english-g3a-source-record.md` 与 `english-g3a-uNN-pNN.md` 页记录 | EN-T-261 | 重写，只记来源与页码 |
| 单元与题库 | `apps/english/assets/data/{index,lesson_map,unit1–6,story_u1}.json`、`question_bank/` | EN-T-263 | 重做，按课组织 |
| 学习数据 | `apps/english/assets/learn/unit1–6.json` | EN-T-265 | 重写（0081 第 1、2 条口径） |
| 音频 | `apps/english/assets/audio/*.wav`、`audio_index.json` | EN-T-267 | 按新词句重做，旧键清理 |
| 配音 | `apps/english/assets/voice/{concept,opening,u1}` | EN-T-271 | 按新故事与动画脚本重做 |
| 插画 | `apps/english/assets/art/words/*.svg`、`art/story`、`art/concept` | EN-T-269 | 按 PEP 词与场景重画（角色、BOSS 等通用美术不动） |
| 故事与动画 | `docs/product/english-u1-storyboard.md`、`english-u1-voiceover.md`、`english-u1-concept-anim-00N.md` | EN-T-271 | 改写主题，情节自写 |
| 产品文档 | `english-features.md`、`english-question-bank.md` 等写死「Greetings」等旧单元名之处 | EN-T-273 | 同步 |
| 测试 | `apps/english/test` 中写死旧词、旧单元名、旧计数的用例（共 256 个测试文件，逐个 grep） | 随各数据行 | 改为从数据读取预期值 |

行号为 WBS 第 29 节分工。第一单元先出样板（词表→题库→学习数据→插画→音频一条龙），审核后其余五个单元按同一模板并行。

## 6. 数据化清单（0082 第 9～11 条）
对照共通 S-54-a 契约（`docs/architecture/shared/textbook-edition-contract.md`，未合并前以本节为预案，合并后以契约为准）：数据按 **版本→册→单元→课** 组织，路径 `assets/<版本>/<册>/…`，版本码 `pep`、册码 `g3a`。

迁移时排查并抽成数据的点（EN-T-273 逐项核对，达到「换回精通版只换数据」）：
1. 单元数量、名称、顺序只从 `index.json` 读，代码不写 `6`、不写单元名。
2. `lesson_map.json`：课数与课名由数据给出，代码不写固定课结构。
3. 音频键、插画路径只由数据引用；缺键由测试扫描（EN-T-276 已在做）。
4. `lib` 与 `test` 中写死的词、句型、单元名：grep 清单入 PR，改为读数据。
5. 版本码与册码由入口参数传入，缺省 `pep/g3a`，不破坏现有 `entry.dart` 签名。
6. 资源路径目前扁平（`assets/data` 等）。是否搬到 `assets/pep/g3a/…` 取决于 S-54-a 定稿：EN-T-263 开工前以契约为准，契约未出则先保持扁平并在数据中写版本码字段。

## 7. 排期与风险
- 顺序：EN-T-260 定稿 → EN-T-261（第一单元先出）→ EN-T-263/265/267/269/271 并行 → EN-T-273 清理与数据化核对 → EN-T-275 验收。
- 风险一：PEP PDF 偏移与页记录错位 → EN-T-261 第一步核对。
- 风险二：音频、插画量大 → 第一单元样板先定模板与速度，再并行。
- 风险三：S-54-a 未出 → 见第 6 节第 6 点，契约出后只做路径搬移。
- 玩法与数值不变，产品内不含课本原文；未成年人与个人信息条款不受影响，上线前法务复核口径不变。

## 8. 自审
- **技术**：目标是代码零改动，只换数据；检查口径见第 6 节，每项可测试；风险已列。通过。
- **趣味**：玩法与奖励沿用；交友、家庭、动物、植物、色彩、数字贴近儿童生活，动物与色彩单元利于插画与故事。通过。
- **故事**：每单元故事与知识点动画改写为 PEP 主题，情节自写，主角与世界观不变，连续性保留。通过。
- **吸引性**：与英语朗读宝同版教材，学生可与课堂同步；奖励与成就不受换版影响。通过。
- **不累（0081）**：沿用「进课到开始学习不超过 2 次点击」与先学后练结构；单课时长与题量不变，不增加每日负担。通过。

结论：自审通过，请总监定稿（EN-T-260）。
