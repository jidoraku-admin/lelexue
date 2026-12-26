# 「看故事」storyFilm 数据项与播放组件（S-59-f）

代码：`packages/shared/lib/story_film/`（`story_film_all.dart` 一次导出）。各科单元页接入见各科 WBS 的单元故事片行（读 storyFilm，没有就不显示）。

制作方法（背景、角色、道具怎么做，出片前检查，先审总图）见 [story-film-production.md](story-film-production.md)。

## 数据项（单元目录里的 storyFilm）
| 字段 | 类型 | 说明 |
|---|---|---|
| id | string | 片子编号 |
| title | string | 片名 |
| url | string | 绝对地址原样用；相对地址拼 `StoryFilmConfig.baseUrl` |
| durationSec | number | 时长（秒） |
| subtitles | [{startMs,endMs,text}] | 字幕，可空 |
| cover | string? | 封面 |
| version | number? | 默认 1 |

`StoryFilm.tryFromJson` 缺字段或类型不对返回 null，不抛错，卡片不显示。

## 使用
- 视频地址前缀只在 `StoryFilmConfig.baseUrl` 一处配置（视频存在 jidoraku03，不进应用包）。
- `StoryFilmCard` 点击才进入播放（0043，不自动播放）；`StoryFilmPlayer` 支持播放、暂停、拖动、重看、跳过，有字幕，看完引导进第一课。
- 后端用 `VideoPlayerStoryFilmBackend`；`buildView()` 放在播放组件上方出画面。
- 打开失败或未配置前缀时，播放组件走替代内容（各科自备）。

## 待验证
网页与手机真机直接播放、拖动进度，需 jidoraku03 视频地址开通后实测；实测通过前 S-59-f 状态保持「进行中」。
