# 最后一轮复查脚本

清单与合格标准：docs/planning/final-recheck/checklist.md。

```
cd apps/hub && flutter build web --release --no-web-resources-cdn
scripts/recheck/run_all.sh apps/hub/build/web /tmp/qa/run1 3 60   # 约 40 分钟（4 核）
```
两个视口（1905×840、360×640）× 五科＋首页并行；本地起静态服务并模拟 `/api/identity`、`/api/data-platform`（预置学生会话，不碰真实账号），深度优先逐个点按钮，每个新页面截图并记录：资源非 200、外部请求（被拦截）、页面异常、声音 `play()` 结果、横向溢出与语义框过小。合并报告在输出目录 REPORT.md，各块 report.md 末尾列「没点到的按钮」。

局限（如实）：只点按钮、不玩游戏整局、不答完考试；声音只在页面自动播放或被点到时才有记录；语义框尺寸小只是线索（如化学「学/练/闯」灯），要对照截图确认；英语等需要登录的入口靠模拟会话进入；要人看的见清单「需要人看的」。
