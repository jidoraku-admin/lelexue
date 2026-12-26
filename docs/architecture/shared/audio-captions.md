# 听力字幕契约（S-76-a）

五科听力类玩法统一接入，不逐个自写。先听，听满两遍后才可看字；开关记在本机。

## 提供的东西（packages/shared，`package:shared/widgets/widgets.dart`）

| 名称 | 作用 |
|---|---|
| `CaptionSettings`（`feedback/caption_settings.dart`） | 开关与遍数门槛。`enabled` 默认 true；`requiredPlays` 默认 2；`canReveal(played)`；`load()` 读本机，`setEnabled()` 写本机（键 `lx_caption_enabled`，不上传） |
| `AudioCaption` | 字幕区。遍数不足只显示「再听 N 遍后可看字」，**不含原文**；听满后显示「看字」按钮，点开显示原文，再点收起；开关关闭时什么都不显示 |
| `CaptionSwitchTile` | 设置页的开关行，即时生效 |

## 接入方式

1. 启动时 `final captions = await CaptionSettings.load();`，一个应用一份，传给各玩法。
2. 玩法自己数「本题已播放遍数」（如英语 `ListeningPlayer.played`），换题归零。
3. 在播放按钮下方放 `AudioCaption(text: 原文, playedCount: 遍数, settings: captions, resetKey: 题号)`。换题时 `resetKey` 变化，已展开的字幕自动收起。
4. 设置页或 hub 设置页放一个 `CaptionSwitchTile(settings: captions)`。
5. 玩法里**不得**在遍数不足时用别的 Text 显示听力原文；选项文字不算原文。

## 约束

- 「听满两遍」按真实播放次数计。
- 没有听力类玩法的学科（化学等）不用接入，在各自 WBS 行写明即可。
- 遍数门槛要改（如考试模式）只改 `CaptionSettings(requiredPlays: n)`，不在玩法里写死。
- 英语玩法接入属英语负责范围（EN-T-467），共通不改 apps/english。

## 验收

`packages/shared/test/widgets/audio_caption_test.dart`：听两遍前无原文、听满后可看字、换题收起、开关关闭全程不显示、设置存本机；golden 390/1280 在 `goldens/audio_caption_*.png`。
