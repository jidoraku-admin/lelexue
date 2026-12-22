# 物理第 2 章美术来源记录（PH-206，物理-32，#5）

依据：docs/architecture/shared/asset-production-pipeline.md 第 4 节；docs/product/physics-ch2-asset-requests.md；决定 0026、0048。

通用字段：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），直接手写 SVG 代码，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-12；`authored_by` = `ai`；人工修改 = 否。提示词摘要仅含画面描述，不含任何个人信息、学生数据、第三方 IP。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch2/valley-bg.svg | PH-U2-A-009 | 回声山谷场景底图：谷口、两侧山壁、玻璃罩台；暖色低饱和，静态无动效，图内无字 |

## 第 2 章第 1 段分镜静态插图（PH-206，#2859）

通用字段同上（工具 = Claude Sonnet 5.5 手写 SVG；生成日期 = 2026-12-12；`authored_by` = `ai`；人工修改 = 否）。对应需求 PH-U2-A-001（段 1 动画）的分镜静帧，静态、图内无字、无闪烁。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch2/e1-s1-string.svg | PH-U2-A-001（E1-S1） | 琴弦振动：弦的两个振动极限位置与声波弧线 |
| story/ch2/e1-s2-vacuum-bell.svg | PH-U2-A-001（E1-S2） | 玻璃罩内的铃、抽气口与管道，铃周围声波变淡 |
| story/ch2/e1-s3-media.svg | PH-U2-A-001（E1-S3） | 空气、水、固体三种介质中的同心圆传声 |
| story/ch2/e2-s1-strings.svg | PH-U2-A-003（E2-S1） | 粗细两根弦：粗弦振幅大、波形疏，细弦波形密；静态，图内无字 |
| story/ch2/e2-s2-tension.svg | PH-U2-A-003（E2-S2） | 拉紧弦前后两条波形曲线（疏→密）与调弦旋钮；静态，图内无字 |
| story/ch2/e2-s3-summary.svg | PH-U2-A-003（E2-S3） | 小结：低频疏波与高频密波并列对照；静态，图内无字 |
| story/ch2/e3-s1-reflect.svg | PH-U2-A-005（E3-S1） | 声波遇山壁折回：去程实线弧、回程虚线弧与往返箭头；静态，图内无字 |
| story/ch2/e3-s2-overlap.svg | PH-U2-A-005（E3-S2） | 原声与回声两条波形间隔太短而叠成一条；静态，图内无字 |
| story/ch2/e3-s3-sonar.svg | PH-U2-A-005（E3-S3） | 蝙蝠与测距仪回声定位，旁有超声同心圆；静态，图内无字 |
| story/ch2/e4-s1-decibel.svg | PH-U2-A-007（E4-S1） | 分贝计表盘三色分区与指针；静态，图内无字 |
| story/ch2/e4-s2-three-places.svg | PH-U2-A-007（E4-S2） | 防止产生、阻断传播、防止进入耳朵三类降噪示意；静态，图内无字 |
| story/ch2/e4-s3-quiet-valley.svg | PH-U2-A-007（E4-S3） | 山谷恢复安静的远景；静态，图内无字 |

## 第 2 章四段整段静态插图（PH-206，#2859）

通用字段同上。与第 3 章 seg 插图对应，作为各段整段动画（Lottie）到位前的静态代替；静态、图内无字、无闪烁。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch2/seg1-vibration.svg | PH-U2-A-001 静态插图 | 段1琴弦振动两个极限位置与向外扩散的声波弧线；静态，图内无字 |
| story/ch2/seg2-pitch.svg | PH-U2-A-003 静态插图 | 段2疏波与密波对照及调弦旋钮；静态，图内无字 |
| story/ch2/seg3-echo.svg | PH-U2-A-005 静态插图 | 段3两侧山壁间声波去程与回程弧线；静态，图内无字 |
| story/ch2/seg4-quiet.svg | PH-U2-A-007 静态插图 | 段4分贝表盘与恢复安静的山谷；静态，图内无字 |

# 物理第 3 章美术来源记录（PH-306，物理-65，#5）

依据：docs/product/physics-ch3-asset-requests.md；决定 0026、0048。通用字段同第 2 章（工具 = Claude Sonnet 5.5 手写 SVG；生成日期 = 2026-12-12；`authored_by` = `ai`；人工修改 = 否）。

| 文件 | 需求 id | 提示词摘要 |
| --- | --- | --- |
| story/ch3/frost-bg.svg | PH-U3-A-009 | 雾凇工坊场景底图：小屋、模拟炉、挂白霜的枝头；低饱和，静态无动效，图内无字 |
| story/ch3/f1-s1.svg | PH-U3-A-001 | 段1 F1-S1：两支温度计，液柱一高一低，箭头示受热上升、受冷下降；静态，无字 |
| story/ch3/f1-s2.svg | PH-U3-A-001 | 段1 F1-S2：冰水与沸水旁各一条刻线；静态，无字 |
| story/ch3/f1-s3.svg | PH-U3-A-001 | 段1 F1-S3：校准后读数稳定，对勾；静态，无字 |
| story/ch3/f2-s1.svg | PH-U3-A-003 | 段2 F2-S1：两块料放进炉子；静态，无字 |
| story/ch3/f2-s2.svg | PH-U3-A-003 | 段2 F2-S2：海波熔化，温度计液柱停住不动；静态，无字 |
| story/ch3/f2-s3.svg | PH-U3-A-003 | 段2 F2-S3：石蜡边软边升温，液柱上升；静态，无字 |
| story/ch3/f3-s1.svg | PH-U3-A-005 | 段3 F3-S1：烧杯里水加热冒出小气泡；静态，无字，无真实烹饪操作 |
| story/ch3/f3-s2.svg | PH-U3-A-005 | 段3 F3-S2：沸腾后气泡变大，温度计液柱停在刻线；静态，无字 |
| story/ch3/f3-s3.svg | PH-U3-A-005 | 段3 F3-S3：撤去热源，火焰消失，温度保持水平线；静态，无字 |
| story/ch3/f4-s1.svg | PH-U3-A-007 | 段4 F4-S1：夜里枝头上方有水蒸气线条；静态，无字 |
| story/ch3/f4-s2.svg | PH-U3-A-007 | 段4 F4-S2：冰晶附在枝头，箭头示意水蒸气上升；静态，无字 |
| story/ch3/f4-s3.svg | PH-U3-A-007 | 段4 F4-S3：固、液、气三态循环示意；静态，无字 |
| story/ch3/seg1-thermometer.svg | PH-U3-A-001 静态插图 | 段1温度计与冰水、热水两杯；静态，图内无字 |
| story/ch3/seg2-melting.svg | PH-U3-A-003 静态插图 | 段2海波与石蜡两杯及温度计；静态，图内无字 |
| story/ch3/seg3-boiling.svg | PH-U3-A-005 静态插图 | 段3烧杯沸腾冒泡与水蒸气；静态，图内无字，无真实烹饪操作 |
| story/ch3/seg4-hoarfrost.svg | PH-U3-A-007 静态插图 | 段4挂霜枝头与冰晶；静态，图内无字 |

## 视觉 v2 单元缩略图与学科主插画（PH-IN-27，#2859）

依据：docs/architecture/shared/ui-visual-v2.md §4；工具 = Claude Sonnet 5.5 手写 SVG；生成日期 = 2026-12-18；`authored_by` = `ai`；人工修改 = 否；原创，不搬课本插图（0003/0012）；静态、图内无字。

| 文件 | 画面 |
| --- | --- |
| assets/art/subject.svg | 学科主插画：灯泡与闪电（S-58-d 出正式版前的兜底） |
| assets/pep/g8a/art/ch01.svg | 机械运动：小车与前进箭头 |
| assets/pep/g8a/art/ch02.svg | 声现象：喇叭与声波 |
| assets/pep/g8a/art/ch03.svg | 物态变化：温度计 |
| assets/pep/g8a/art/ch04.svg | 光现象：光线经镜面反射 |
| assets/pep/g8a/art/ch05.svg | 透镜：凸透镜与折射光线 |
| assets/pep/g8a/art/ch06.svg | 质量与密度：量杯 |
