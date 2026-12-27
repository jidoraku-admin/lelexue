# 讲解片与故事片播放地址方案（内部测试期，只读调研，未上传、未部署）

日期：2026-12-27。依据：S-76-m（PR #7536）、`docs/data/*-film-manifest.json`、成片清单 1225、Cloudflare 官方文档。

## 1. 启动配置要填什么
- 唯一入口：`packages/shared/lib/story_film/story_film.dart` 的 `StoryFilmConfig.baseUrl`，由构建参数 `LELEXUE_FILM_BASE_URL` 提供。
- 构建时：`flutter build web --dart-define=LELEXUE_FILM_BASE_URL=https://<片子域名>/`（末尾有无 `/` 都可，代码会补）。例：`https://films.jidoraku.com/`（域名用 Cloudflare 上已有的 jidoraku.com 建二级域名，不另买）。
- 不配置时地址为空，各科退回原来的卡片或文字讲解（MA-180 等行已要求不留白）。
- 清单里 `file` 是相对路径（如 `ma/ma-u1-story-01-0508d1f7-v3.mp4`），播放地址 = 前缀 + `file`；字幕 `subtitle` 同理。绝对地址（http/https）原样使用。

## 2. 片子数量与大小
- 成片清单：讲解片 70 部（英语 12、数学 8、语文 约 40、物理与化学其余），故事片已定稿 5 部左右（英语 u1/u2，数学 u1/u3，语文 u3）。总计约 75 部，每部另有同名 .vtt 字幕。
- 大小清单里没有（只有时长）。参考：项目文件夹里 237 个 mp4（含各版本），合计约 1.5 GB，单个最大约 19 MB（资料库上限 20 MB，超限的放了压缩版）。据此估计最新版 75 部合计约 0.5～0.8 GB，最大单个约 20 MB 上下。**实数待 jidoraku03 上 `dir` 一次得出（容器读不到那台电脑），未核实。**

## 3. Cloudflare 方案对比（官方文档，2026-12-26 取）
| | Pages 单独项目 | R2 公开桶 |
|---|---|---|
| 单文件上限 | 25 MiB（文档原话；超过建议放 R2） | 官方定价页未写，另见 R2 limits 页（待核）；单对象远大于本案需要 |
| 数量上限 | 免费版每站 20,000 文件 | 无此限 |
| 费用 | 静态托管免费；免费版每月构建 500 次 | 免费额度 10 GB-月存储、100 万次 A 类、1000 万次 B 类；**出口流量免费**；超出 $0.015～0.0185/GB-月（2027-01-01 起 Standard 为 $0.0185） |
| 要不要绑卡 | 不需要 | 官方定价页未写明；据常见经验开通 R2 需在账户绑支付方式（即使不超免费额度），**待用户在控制台确认** |
| 备注 | 最大片约 19～20 MB，贴着 25 MiB 上限，之后出新片很可能超限；每次换片要重新部署整站 | 换片只传单个文件，可设缓存与跨域头；正式上线换阿里云 OSS 时同样只改前缀 |

建议：先看用户账户能否免绑卡开通 R2。能 → 用 R2（`films` 桶 + 二级域名 films.jidoraku.com，跨域头允许 lelexue.jidoraku.com）。不能或不愿绑卡 → 临时用 Pages 单独项目（所有片压到 25 MiB 以内，单文件超限的用压缩版），正式阶段再换。10 GB 免费存储对 0.8 GB 绰绰有余，内部测试期费用为 0。

## 4. 片名、目录与各科 storyFilm 数据对应
- 各科清单：`docs/data/{math,english,chinese,physics,chemistry}-film-manifest.json`（英语另有 `apps/english/assets/data/pep/film_manifest.json`，语文 `apps/chinese/assets/tongbian/g3a/chinese-film-manifest.json`，物理 `apps/physics/assets/pep/g8a/explain/film_manifest.json`，化学见 `chemistry_units.json`）。规则：只改清单的 status/version/file/subtitle，不改代码（0086、0095）。
- 对象路径约定：`<学科缩写>/<片名>-<8位哈希或vN>-v<版本>.mp4`，旁边同名 `.vtt`（如 `ma/ma-u1-clip-01-f7677482-v4.mp4`）。上传时按此路径放到桶（或 Pages 的 `ma/` 目录）根，清单里的 `file` 就能原样拼接。
- 现状缺口：jidoraku03 上成片是中文长文件名（`讲解片/成片/<科目>/<单元>/…-第N版.mp4`）与故事片目录 `films/`，要先用脚本改成清单里的 `file` 名（含哈希与版本）再上传；清单里还有「待片」状态的片，应跳过。「定稿」状态以清单为准，成片清单里语文第一单元、数学第二单元等故事片仍在重做，未定稿的不上传。

## 5. 需要用户做的事
1. 决定用 R2 还是 Pages；用 R2 的话，在 Cloudflare 控制台确认能否开通（是否要绑卡）。不绑卡就选 Pages。
2. 允许在 Cloudflare 的 jidoraku.com 下建二级域名（如 films.jidoraku.com）；这一步 jidoraku02 的浏览器已登录，可由我们自己操作，用户只需同意。
3. 同意上传：成片清单里列的是用户电脑上的文件，上传由 jidoraku03 或 jidoraku02 的会话做；上传凭证只走环境变量，不进聊天。
4. 上传后，测试网站的构建带 `--dart-define=LELEXUE_FILM_BASE_URL=…`；更新测试网站须用户明确要求时才做。

未做：任何上传、部署、建域名、改构建参数。
