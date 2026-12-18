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

# 语文第 4 章（第 2 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（4-1…4-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch4/4-1.svg | CN-U2-A-001 | 秋风谷全景，落叶铺成金色小路 |
| story/ch4/4-2.svg | CN-U2-A-002 | 小芽踩在落叶上，叶子轻轻飘起 |
| story/ch4/4-3.svg | CN-U2-A-003 | 枫婆婆在路尽头招手 |
| story/ch4/4-4.svg | CN-U2-A-004 | 风吹过，叶片上浮现音符线条（无文字） |
| story/ch4/4-5.svg | CN-U2-A-005 | 两棵枫树，叶片落回枝头（动画时依次渐亮，间隔 ≥1s） |
| story/ch4/4-6.svg | CN-U2-A-006 | 枫婆婆微笑，小芽挥手 |

说明：SVG 1280×720，图内无文字、无闪烁；枫婆婆为抽象卡通枫叶形象，沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch4-voice-manifest.json），音频入库前不登记 voice/ch4。

# 语文第 5 章（第 3 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（5-1…5-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch5/5-1.svg | CN-U3-A-001 | 预测桥全景，犟龟爷爷在桥上慢慢爬 |
| story/ch5/5-2.svg | CN-U3-A-002 | 小芽在桥头看犟龟爷爷 |
| story/ch5/5-3.svg | CN-U3-A-003 | 犟龟爷爷停在桥中，小芽请玩家先猜（气泡，无文字） |
| story/ch5/5-4.svg | CN-U3-A-004 | 桥对岸三条小路，各有一枚彩色圆点 |
| story/ch5/5-5.svg | CN-U3-A-005 | 一条小路亮起（动画时柔和渐亮 1 次，约 1s） |
| story/ch5/5-6.svg | CN-U3-A-006 | 小芽与犟龟爷爷在桥上并肩，预测桥安静 |

说明：SVG 1280×720，图内无文字、无闪烁；犟龟爷爷为抽象卡通乌龟形象，沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch5-voice-manifest.json），音频入库前不登记 voice/ch5。

# 语文第 6 章（第 4 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（6-1…6-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch6/6-1.svg | CN-U4-A-001 | 童话岛全景，草丛里一只会蹦的宝葫芦 |
| story/ch6/6-2.svg | CN-U4-A-002 | 小芽追上宝葫芦 |
| story/ch6/6-3.svg | CN-U4-A-003 | 宝葫芦打开盖子，盖上浮出一幅小画（无字） |
| story/ch6/6-4.svg | CN-U4-A-004 | 小芽与宝葫芦走向树洞（动画时淡入淡出，≥1s） |
| story/ch6/6-5.svg | CN-U4-A-005 | 洞里小路很长，萤光点点缓缓漂浮 |
| story/ch6/6-6.svg | CN-U4-A-006 | 出洞见阳光，小芽、宝葫芦与蚂蚁并排 |

说明：SVG 1280×720，图内无文字、无闪烁；宝葫芦为圆滚滚笑脸葫芦（不画魔法爆炸），沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch6-voice-manifest.json），音频入库前不登记 voice/ch6。

# 语文第 7 章（第 5 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 4 节（7-1…7-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch7/7-1.svg | CN-U5-A-001 | 观察亭全景，翠鸟落在亭边栏杆 |
| story/ch7/7-2.svg | CN-U5-A-002 | 小芽在亭中望向翠鸟 |
| story/ch7/7-3.svg | CN-U5-A-003 | 特写放大翠鸟（静态，无字） |
| story/ch7/7-4.svg | CN-U5-A-004 | 翠鸟俯冲入水，水纹散开（线条，无强对比） |
| story/ch7/7-5.svg | CN-U5-A-005 | 翠鸟回岸，小芽与翠鸟并排 |
| story/ch7/7-6.svg | CN-U5-A-006 | 小芽在观察亭中微笑，翠鸟在栏杆 |

说明：SVG 1280×720，图内无文字、无闪烁；翠鸟为抽象卡通蓝羽小鸟，沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch7-voice-manifest.json），音频入库前不登记 voice/ch7。

# 语文第 8 章（第 6 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（8-1…8-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch8/8-1.svg | CN-U6-A-001 | 海面全景，缓慢推近，蓝海浅深分明 |
| story/ch8/8-2.svg | CN-U6-A-002 | 渔帆旁，小芽指着渔帆与沙滩 |
| story/ch8/8-3.svg | CN-U6-A-003 | 小兴安岭林海，树木茂密 |
| story/ch8/8-4.svg | CN-U6-A-004 | 小芽与小朋友在海滨读生字（帆、渔、滩、景） |
| story/ch8/8-5.svg | CN-U6-A-005 | 林海与山坡，景色优美（静图，无渐变） |
| story/ch8/8-6.svg | CN-U6-A-006 | 小芽在海滨小城，渔帆与树林并排，欢喜朗读 |

说明：SVG 1280×720，图内无文字、无闪烁、无渐变动画（静图）；沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch8-voice-manifest.json），音频入库前不登记 voice/ch8。

# 语文第 9 章（第 7 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（9-1…9-6）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch9/9-1.svg | CN-U7-A-001 | 山林全景，小芽立在山坡 |
| story/ch9/9-2.svg | CN-U7-A-002 | 风吹松枝，音符线条飘出 |
| story/ch9/9-3.svg | CN-U7-A-003 | 小雨落下，水塘水纹一圈圈散开 |
| story/ch9/9-4.svg | CN-U7-A-004 | 溪边小鱼，近景（静图） |
| story/ch9/9-5.svg | CN-U7-A-005 | 小芽把手放耳边静静听 |
| story/ch9/9-6.svg | CN-U7-A-006 | 琴形竹与小芽，天空放晴 |

说明：SVG 1280×720，图内无文字、无闪烁；沿用第 1 章画风。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch9-voice-manifest.json），音频入库前不登记 voice/ch9。

# 语文第 10 章（第 8 单元）美术来源记录（CH-50，语文-157，#4）

依据：docs/product/chinese-unit2-8-story-art-voice-script.md 第 3 节（10-1…10-6）与定稿正文 chinese-story-u2-u8.json 第 8 单元（争气桥、司马光）；0026、0043、0048。通用字段（以下 6 个素材相同）：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），脚本拼装手写 SVG 图形，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-11；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含角色与画面描述，不含个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch10/10-1.svg | CN-U8-A-001 | 清晨拱桥，司马光立在桥上 |
| story/ch10/10-2.svg | CN-U8-A-002 | 小芽与司马光并排站在桥边 |
| story/ch10/10-3.svg | CN-U8-A-003 | 木桌前，司马光坐着思考（不画水、不画险情） |
| story/ch10/10-4.svg | CN-U8-A-004 | 桥边小鸟停落，小芽与司马光一同看 |
| story/ch10/10-5.svg | CN-U8-A-005 | 司马光静立桥上，小鸟飞过 |
| story/ch10/10-6.svg | CN-U8-A-006 | 朝阳升起，小芽与司马光并肩站在桥上 |

说明：SVG 1280×720，图内无文字、无闪烁（静图）；沿用第 1 章画风；只表现勇气与互助，不画落水、受伤、危险场面（0043）。图中人物依定稿正文取司马光（脚本表中「小石」为旧稿，以 CH-RV-76 定稿正文为准）。配音音频待 CI 以 Piper 生成（清单 docs/data/chinese-story-ch10-voice-manifest.json），音频入库前不登记 voice/ch10。

## 视觉 v2 单元缩略图（CH-71，S-43-73 定稿 §4）

通用字段：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），直接手写 SVG，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-18；`authored_by` = `ai`；人工修改 = 否。扁平圆角、无描边、语文橙红系；原创，不搬课本插图（0003/0012），图内无字。

| 文件 | 画面 |
| --- | --- |
| tongbian/g3a/art/unit/u1.svg | 大树与校园小路（第一单元） |
| tongbian/g3a/art/unit/u2.svg | 金色落叶与雨滴（第二单元，秋天） |
| tongbian/g3a/art/unit/u3.svg | 小乌龟（第三单元，童话） |
| tongbian/g3a/art/unit/u4.svg | 葫芦与星光（第四单元，想象） |
| tongbian/g3a/art/unit/u5.svg | 水鸟与金色草地（第五单元，观察） |
| tongbian/g3a/art/unit/u6.svg | 海岛、山与浪（第六单元，祖国风光） |
| tongbian/g3a/art/unit/u7.svg | 耳朵与声波（第七单元，自然的声音） |
| tongbian/g3a/art/unit/u8.svg | 大碗与热气（第八单元，品格） |
| subject-chinese.svg | 翻开的书（学科主插画兜底） |
