# R4 线与角工作台

【开发｜数学｜#4438】范围：第 5 单元 1、2、5 课（线段射线直线、圆规、整理），并补 3、4 课题量。模板 T7 线与角（新增，吸收现有 `CornerCard`）。通用要求见 [README.md](README.md)。**建议拆成 R4a 线（延伸、比长短）、R4b 角（生活里找角）两个实现行。**

## ①玩法规则与动手怎么学会
- 延伸：拖线段端点，看线段能不能向一端、两端延伸；变射线、变直线，学生自己发现「端点」「无限延伸」。
- 比长短：用圆规卡尺子量出两条线段相等（圆规开口拖到一条线段上，再搬到另一条上比）。
- 角：转角卡与三角尺的直角比，判锐角、直角、钝角；「生活里找角」在图上点出角。
- 判定：延伸方向、角度范围由数据给，判定函数只比数据。
- 玩法类型：几何拖拽类（拖手柄、转角卡）。

## ②文件结构与类名
- `lib/build/geometry_judge.dart`：`GeometryItem{id, knowledgePointId, prompt, mode(extend|compare|findAngle), lineKind, endpoints, targetKind, angleRangeDeg, objectImage, hint}`；`judgeGeometry`；`parseGeometryItems`。
- `lib/build/geometry_page.dart`：`GeometryPracticePage`；现有 `angle_page.dart`、`angle_judge.dart` 保持可用，新模板调用而不复制。
- 数据：`assets/pep/g3a/data/math-g3-unit05-geometry-items.json`。测试：`test/geometry_judge_test.dart`、`test/geometry_test.dart`。

## ③状态管理
手柄位置放页面 State，坐标用逻辑单位，不依赖屏幕像素（便于测试）；判定函数纯 Dart。

## ④接口
共通同 README §B。题库：`variant: "extend"`、`"compare_length"`、`"find_angle"`；`angle` 增「生活里找角」变体（读取现有 `angle` 数据，不改）。

## ⑤数据字段（新课只填）
线型、端点位置、目标判定（延伸方向、角度范围）、生活物体图。

## ⑥样板
`lib/build/angle_page.dart` + `angle_judge.dart`（同单元，已有判定与页面分层）。

## ⑦专属测试
- 线段只能向两端有限延伸判对「线段不可延伸」；射线仅一端。
- 直角判定的边界（89°、90°、91° 的容差由数据给）。
- 圆规量等长：误差内判对。
- 图片素材缺失时降级为文字，不崩溃。

## ⑧成长主线（不实现）
产出：角卡（直角、锐角、钝角各一张）、圆规；读取：学会直角后才能用三角尺比大小。事件名 `math.geometry.done`。
