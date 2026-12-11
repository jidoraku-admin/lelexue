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

# 语文第 3 章美术来源记录（CH-03-e3，语文-33，#1103）

依据同上。通用字段（以下 9 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-05；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| gugu.svg | CN-U1-A-022 | 圆滚滚猫头鹰，表情平静，棕黄暖色 |
| story/ch3/3-1.svg | CN-U1-A-023 | 小芽对着模糊（半透明）的字种子皱眉 |
| story/ch3/3-2.svg | CN-U1-A-024 | 小芽转向镜头，箭头指向树上的咕咕 |
| story/ch3/3-3.svg | CN-U1-A-025 | 咕咕平静看向小芽 |
| story/ch3/3-4.svg | CN-U1-A-026 | 咕咕用翅尖指向字种子，旁边出现示例种子 |
| story/ch3/3-5.svg | CN-U1-A-027 | 小芽靠近咕咕，认真跟读 |
| story/ch3/3-6.svg | CN-U1-A-028 | 种子变清晰（动画时淡入 1 次约 1s） |
| story/ch3/3-7.svg | CN-U1-A-029 | 咕咕眯眼微笑 |
| story/ch3/3-8.svg | CN-U1-A-030 | 小芽开心，森林明亮 |

说明：同第 1、2 章，SVG 1280×720，图内无文字、无闪烁。

# 语文第 4 章（第 2 单元·金秋时节）美术来源记录（CH-50，语文-157，#2473）

依据：docs/product/chinese-u2-u8-story-assets.md；docs/product/chinese-unit2-8-story-art-voice-script.md；依 0048 标注来源。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch4/4-1.svg | CN-U2-A-001 | 秋风谷全景，枫树与落叶，风用线条表现 |
| story/ch4/4-2.svg | CN-U2-A-002 | 小芽站在落叶间 |
| story/ch4/4-3.svg | CN-U2-A-003 | 枫婆婆（枫叶形和蔼老婆婆）招手，小芽在旁 |
| story/ch4/4-4.svg | CN-U2-A-004 | 小芽听风，枫婆婆在侧，风线条 |
| story/ch4/4-5.svg | CN-U2-A-005 | 枫婆婆居中微笑，小芽在旁，落叶 |
| story/ch4/4-6.svg | CN-U2-A-006 | 秋风谷热闹，小芽与枫婆婆并排 |

说明：SVG 1280×720，图内无文字、无闪烁；配音待 CI 生成（清单 docs/data/chinese-story-ch4-voice-manifest.json，状态 audio-pending）。
