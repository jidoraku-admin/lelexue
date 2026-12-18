# 化学视觉 v2 单元缩略图来源记录（C-IN-24，#3437）

依据：docs/architecture/shared/ui-visual-v2.md §4、§7 第 1 条；0003/0012（不搬课本插图）；0048（标注来源）。

通用字段：工具 = Claude Sonnet 5.5（claude-sonnet-5-5），直接手写 SVG 代码，不用图像模型；种子或参数 = 无；生成日期 = 2026-12-18；`authored_by` = `ai`；人工修改 = 否。全部原创，无第三方 IP，图内无字，不含个人信息。

| 文件 | 内容 |
| --- | --- |
| unit01.svg | 第一单元：试管与酒精灯 |
| unit02.svg | 第二单元：云与氧气泡 |
| unit03.svg | 第三单元：原子轨道 |
| unit04.svg | 第四单元：水滴与波浪 |
| unit05.svg | 第五单元：天平 |
| unit06.svg | 第六单元：钻石 |
| unit07.svg | 第七单元：火焰与闪电 |
| fallback.svg | 缺图兜底：化学烧瓶（S-58-d 学科主插画出图后可替换） |

路径写在 `assets/<版本>/<册>/data/chemistry_units.json` 的 `thumb` 与 `fallbackThumb`，代码不写死。
