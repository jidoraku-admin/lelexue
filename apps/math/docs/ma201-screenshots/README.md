# MA-201 单元测试样板：hub 实构建截图（2026-12-30）

用 `flutter build web --profile --dart-define=HUB_DEV_USER_ID=test-u1 --dart-define=LELEXUE_UNLOCK_ALL=true` 构建 hub，Playwright 点语义树走一遍：数学 → 第三单元 → 单元测试 → 开始考试 → 20 题逐题作答 → 交卷 → 结果 → 回去补学（跳到对应课）。手机 390×844 与宽屏 1280×800 各一次，无页面报错。

- phone_1intro / wide_1intro：入口页
- phone_3q1sel / wide_3q1sel：作答页（选中只变色，不显示对错）
- phone_6result / wide_6result：结果页（分数、各知识点、回去补学）
- phone_7study：点「回去补学」后进入对应课的学习页

宽屏截图是收窄居中补丁（S-82-b 补）之前的版本，内容铺满整行；补丁后限宽 720。
