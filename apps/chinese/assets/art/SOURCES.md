# 语文第 1 章美术来源记录（CH-03-e1，语文-31，#1090）

依据：docs/architecture/shared/asset-production-pipeline.md 第 4 节；docs/product/chinese-art-spec-storyboard.md。依 0048 标注来源。

通用字段（以下 12 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），直接手写 SVG 代码，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-05；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含任何个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| xiaoya.svg | CN-U1-A-001 | 头顶嫩芽的圆脸卡通小孩，抽象风，暖绿浅黄，深褐描边 |
| daqing-yeye.svg | CN-U1-A-002 | 粗壮大青树，树干带慈祥“脸”，暖绿 |
| zi-seed.svg | CN-U1-A-003 | 小种子，图内无字 |
| story/ch1/1-1.svg | CN-U1-A-004 | 字之森全景，大青树居中 |
| story/ch1/1-2.svg | CN-U1-A-005 | 小芽跑向大青爷爷并招手 |
| story/ch1/1-3.svg | CN-U1-A-006 | 树枝摇晃，字种子飘落到坡上 |
| story/ch1/1-4.svg | CN-U1-A-007 | 小芽指着坡上种子 |
| story/ch1/1-5.svg | CN-U1-A-008 | 8 颗种子带柔光（动画时逐颗渐亮，间隔 ≥1s） |
| story/ch1/1-6.svg | CN-U1-A-009 | 种子飞回树 |
| story/ch1/1-7.svg | CN-U1-A-010 | 第二批 8 颗种子带柔光 |
| story/ch1/1-8.svg | CN-U1-A-011 | 种子挂回枝头 |
| story/ch1/1-9.svg | CN-U1-A-012 | 小芽挥手 |

说明：分镜图以 SVG 交付（流程文档第 5 节“SVG 优先”，体积远小于 150 KB），代替分镜规范第 4 节的 WebP；尺寸仍为 1280×720。静图不含文字，不含闪烁（1-5、1-7 的渐亮由 S-41-b 动画交付再定）。

# 语文第 2 章美术来源记录（CH-03-e2，语文-32，#1097）

依据同上。通用字段（以下 9 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），用脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-05；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| huahuajie.svg | CN-U1-A-013 | 大花形象，粉色花瓣为发，圆脸，暖色 |
| story/ch2/2-1.svg | CN-U1-A-014 | 风线吹过花园，花花姐被吹歪，水滴（不画破坏场面） |
| story/ch2/2-2.svg | CN-U1-A-015 | 花花姐着急，花瓣散开 |
| story/ch2/2-3.svg | CN-U1-A-016 | 小芽面向镜头 |
| story/ch2/2-4.svg | CN-U1-A-017 | 小芽吹笛，音符与花瓣飘动相碰 |
| story/ch2/2-5.svg | CN-U1-A-018 | 小芽示意，箭头指向花花姐 |
| story/ch2/2-6.svg | CN-U1-A-019 | 花瓣排成一列（动画时缓动） |
| story/ch2/2-7.svg | CN-U1-A-020 | 花花姐展开花瓣（动画时渐亮一次约 1s） |
| story/ch2/2-8.svg | CN-U1-A-021 | 风停，花园恢复，太阳，花花姐微笑 |

说明：同第 1 章，SVG 1280×720，图内无文字、无闪烁；“风”只用线条表现。
