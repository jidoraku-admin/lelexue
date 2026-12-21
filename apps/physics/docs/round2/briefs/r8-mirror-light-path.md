# R8 平面镜成像并入光路模板（模板 T2）

依据：`../assessment.md` R8（平面镜成像 3.0；直线传播、反射 3.3 保留并入）。通用约定见 [README.md](README.md)，T2 骨架见 [r1-templates.md](r1-templates.md)。**样板（光路）：`lib/ch04_refraction_series_page.dart`（`Ch04RefractionSeriesPage`，折射拖拽光路，趣味 3.8）**。同时作 4-1～4-4 学习屏只读版。

## 1. 玩法与动手
一个光源、一面镜（或挡板、水面）和一个目标点。学生拖动物体、镜面或入射角，画面实时画出光线与虚像（虚线）；目标：
- 平面镜：让像落到指定点（物像等距、像与物等大）。
- 反射：调入射角让反射光射中靶（反射角＝入射角，量角器显示）。
- 直线传播：移动挡光板与光屏，让影子/小孔的像变大变小。
学会：像到镜的距离等于物到镜的距离；反射角等于入射角；光在均匀介质里沿直线传播。错了提示偏了多少和原因。

## 2. 文件结构与类名
- `lib/templates/t2_light/t2_optics.dart`（纯逻辑）：
  ```dart
  typedef Pt = ({double x, double y});
  class Ray { const Ray(this.origin, this.angleRad); final Pt origin; final double angleRad; }
  class OpticElement { const OpticElement({required this.type, required this.pos, this.angleRad = 0, this.f = 0, this.n = 1}); final String type; /* mirror/lens/prism/medium/screen/block */ final Pt pos; final double angleRad, f, n; }
  List<({Pt a, Pt b, bool virtual})> traceRay(Ray r, List<OpticElement> els);
  double reflectAngle(double incRad);                       // = incRad
  double refractAngle(double incRad, double n1, double n2); // 斯涅尔，全反射返回 NaN
  Pt mirrorImage(Pt obj, OpticElement mirror);              // 平面镜虚像位置
  ```
- `lib/templates/t2_light/t2_light_page.dart`：`class T2LightPathPage extends StatefulWidget`（构造同 r1 骨架）；私有 `_RayPainter`、`_DraggableElement`。折射页的拖拽实现先读后复用，**不复制粘贴**，把共同部分抽到 `t2_drag.dart`。
- 数据：`ch04-observation-mirror-image.json`、`ch04-observation-reflection.json`、`ch04-straight-light-observation.json` 的场景转成 `t2_scenes_ch04.json`：`scenes[{id, kind, source, elements[], target{pos,r}, goalType, explain}]`；原观测页与数据保留到验收通过。

## 3. 状态管理
`_elements`（可拖拽元素位置列表，纯 Dart 值）、`_selected`、`_hit`、`_tier`、`_misses`；光路每次拖动由 `traceRay` 重算，不缓存。

## 4. 共通组件与接口
`LxButton`；`DragBuildView` 不用于连续拖拽（那是槽位式），本页用自有手势；题库：`s3` 类题保留进 R10。

## 5. 单元测试
`reflectAngle` 恒等；`refractAngle` 空气→水、全反射 NaN；`mirrorImage` 对称性（像与物关于镜面对称，距离相等）；`traceRay` 经镜反射后角度；场景数据校验每个 `goalType: hit` 至少存在一个可命中的元素摆放（用小网格枚举）；`testWidgets`：拖动镜→光路 painter 参数变→命中→`onDone`；readOnly 无目标；降档。

## 6. 不累七条
①5 场景可停；②一屏一光路；③无计时；④同类连续 ≤3；⑤连错降档（放大目标半径）；⑥通过先肯定；⑦无社交。

## 7. 来源与许可证
玩法类型：光束引导类解谜（只借类型）；光学公式为通用定律；自写 `CustomPainter`；不新增依赖。
