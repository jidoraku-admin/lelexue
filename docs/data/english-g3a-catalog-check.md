# 英语三年级上册：目录与词表核对（WBS 3.1，EN-T-015，英语-11、12）

- 签名：【开发｜英语｜#826】，来源 issue：#826，Refs #2
- 核对日期：2026-12-05
- 范围：只核对仓库内已有的数据与原文页，不新增教材原文。原文 PDF 位于真人提供的 smartedu_pdfs，不在仓库内；仓库内仅有 `docs/source-texts/english-g3a-u02-*`、`u03-*`（各 12 页，共 24 页）。

## 一、仓库内数据的一致性（通过）

| 项目 | 结果 |
|---|---|
| 官方目录（0006 §六、`english-v0.16-revision.md` §6.1） | 两处一致：Unit 1 Greetings、Unit 2 School things、Unit 3 Toys、Revision 1、Unit 4 Friends、Unit 5 Drinks and fruits、Unit 6 Food、Revision 2、Appendix |
| 词表 `english-g3a-vocab.json` | 136 条，Unit 1–6 为 24、26、23、18、26、19 条；每单元页码范围按单元递增（4–8、16–18、28–32、44–48、54–60、66–70） |
| 词表重复词 | 仅 `have` 跨单元重复出现（正常复现，不是缺陷） |
| 附录词头 | 与词表差集比对记录为无缺漏（沿用 `english-g3a-appendix-vocab.json` 的记录，本次未重新比对原页） |
| 句型与知识点清单 | Unit 1 六个知识点与六条句型一一对应；Unit 2、3 清单为 v0 草稿，见下节 |

## 二、与 docs/source-texts 原文页的对照（发现冲突）

`docs/source-texts/english-g3a-u02-p14…p25`、`u03-p26…p37` 的内容与词表、句型数据不是同一套教材：

- 原文页出现 `I say "Hi!" / I share. / I help.`、`Self-check: I can say the names of body parts`、`This is my mum. / This family is small.`、`What wild animals do you know?`、`What's this? It's a fox / elephant / monkey / panda / lion / tiger`。主题是交友、家庭、动物。
- 这与 0006 §六 记录的第三方（dzkbw，2024 秋版）目录一致：Making friends、Different families、Amazing animals；与官方 2022 修订版目录（School things、Toys）不一致。
- 在这 24 页中，下列 Unit 2、3 句型没有命中：`I can't find my ___`、`Can I use your ___`、`Sorry, I don't have a ___`、`You're welcome`、`It's nice`、`Can I play with your toy`、`gift for you`、`birthday`。能对上的只有 `What's this? / It's a ___`（Unit 3，p36–37），但语境是动物园。
- 页码对不上：词表记录 Unit 2 词汇在课本第 16–18 页、Unit 3 在第 28–32 页；`u02-p16` 实为 Self-check（交友），`u02-p25`、`u03-p26` 是家庭。
- 文件名里的 `u02`、`u03` 与页内容也不对应：`u02-p14…p25` 实际覆盖交友与家庭，`u03-p26…p37` 覆盖家庭与动物。

### 推断（未经 PDF 逐页确认）

真人提供的 smartedu_pdfs 文件很可能是 2024 秋版教材，而 0006 §七 确认的标注依据是国家平台 2022 修订版。若属实，`docs/source-texts/english-g3a-*` 不能用来核对现有词表与句型，Unit 2、3 的 v0 知识点清单也因此一直无法核对（`english-g3a-knowledge-points.json` 的 status 已写明「docs/source-texts 中尚无英语原文」）。

## 三、结论与后续

1. 官方目录、词表、附录、句型之间在仓库内自洽，3.1 的仓库内部分通过。
2. 与 PDF 核对仍未完成：Unit 1 没有任何原文页入库（`u01` 缺失）；已入库的 24 页与现有数据所属版本疑似不同。
3. 需要项目总监裁定核对依据：沿用 0006 §七 的 2022 修订版，则需要重新提供对应 PDF；若改用 2024 版，则目录、词表、句型全部要重做，属于大事。本 PR 不改任何数据，不改教材依据。
4. 裁定前，WBS 1.7（Unit 1 数据录入）依赖的 3.1 视为部分完成，1.7 不开工。
