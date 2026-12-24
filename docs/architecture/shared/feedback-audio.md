# 对错反馈视听（S-73-b）

- 组件：`AnswerFeedback`（packages/shared/lib/widgets/answer_feedback.dart）。答对＝绿色对勾＋弹跳＋短音；答错＝中性橙色卡片＋抖动＋低音＋原因说明。系统开启「减少动画」时只保留图标与文字。
- 设置：`FeedbackSettings`（静音、音量，只存本机）。静音、音量为 0 或无音频后端时，组件显示「声音已关闭」小标，作为声音的可见替代。
- 播放：`FeedbackSound` 经 `FeedbackSoundBackend.playWav` 播放；后端由各科或 hub 注入（例如 audioplayers 的 BytesSource），失败静默。共通包不新增音频依赖。
- 素材来源登记：两段音效由 `synthesizeTone` 用纯正弦波在代码中合成（答对 C5→G5 上行两音，答错 A3 低音），不含第三方素材，无需额外许可证，随仓库代码发布。
- 设置面板：`FeedbackSettingsPanel`（静音开关＋音量滑块，静音时滑块置灰），放进各科或 hub 设置页即可。
- 默认实例：hub 启动时安装 `FeedbackSound.instance`（audioplayers 后端，apps/hub/lib/feedback_audio.dart）；`AnswerFeedback` 不传 `sound` 时自动使用，各科只需放组件，不必自接音频。
- 各科接入：由各科对话在自己目录接入（在 #4255 提需求），本 PR 只交付共通部分。
- hub 入口：「我的成长」页右上角音量图标打开底部面板（FeedbackSettingsPanel）；未安装默认实例时不显示。

## 各科接入说明（给各科对话，在自己目录内做）

1. 用法：在答题结果处放 `AnswerFeedback(correct: ok, why: 原因一句话)`，不必传 `sound`；hub 启动已安装默认实例（apps/hub/lib/main.dart），子科目页嵌在 hub 内即自动有声。
2. 答错必须给 `why`：说明错在哪或正确做法，一句话，不写「答错了」这类空话；答对可用 `why` 放补充。
3. 不要再自写「答对」小字或自播音效；旧的一行小字改成本组件，避免重复。
4. 单独运行子科目 app（不经 hub）时没有默认实例，组件会显示「声音已关闭」小标，属预期；需要声音时在该 app 的 main 里照 hub 安装 `FeedbackSound.instance`。
5. 测试：组件测试里不传 `sound` 即可，静音与无后端路径已由共通测试覆盖；各科只需断言结果页含该组件与原因文案。
6. 设置入口：hub「我的成长」页右上角音量图标；各科不必另做设置页。
