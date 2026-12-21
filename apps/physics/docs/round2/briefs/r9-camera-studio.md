# R9 摄影棚（第五章凸透镜成像，模板 T2）

依据：`../assessment.md` R9（凸透镜成像 2.8，widget 回退绘制）。通用约定见 [README.md](README.md)，T2 骨架见 [r1-templates.md](r1-templates.md)。样板：现有 `lib/ch05_lens_image_observation_page.dart`（`Ch05LensImageObservationPage`，数据 `ch05-observation-lens-image.json`，逻辑 `ch05_lens_image_observation.dart`）与 R8 的 `T2LightPathPage`。同时作 5-1～5-3 学习屏只读版。

## 1. 玩法与动手
光具座：蜡烛（物）、凸透镜、光屏。学生**拖动蜡烛和光屏**，光线实时画出；找到光屏上清晰的像时屏边亮起「对焦成功」，随即填「像的性质」三个小开关（倒/正、放大/缩小/等大、实/虚）。随后系统提示当前物距区间对应的器件：照相机（u>2f）、投影仪（f<u<2f）、放大镜（u<f，虚像用「眼睛看过去」模式）。学会：成像性质随物距变化，三种器件各占一个区间。

## 2. 文件结构与类名
- 逻辑复用 `t2_optics.dart` 并补：`({bool real, bool inverted, double mag, String device})? lensImage(double f, double u)`（u==f 返回 null＝不成像；`device` 为 `camera/projector/magnifier`）、`double imageDistance(double f, double u)`（1/v = 1/f − 1/u）。
- 页面 `lib/templates/t2_light/camera_studio_page.dart`：`class CameraStudioPage extends StatefulWidget`（构造同 r1 骨架）；现有页的「widget 回退绘制」改为 `CustomPainter`，经 S-12 动画封装 `AnimationService`（现有 `buildPhysicsAnimationService()`）。
- 数据 `camera_studio.json`：`scenes[{id, f, uRange, screenRange, ask:[property…], explain}]`；`f` 取 5/10/15 cm 三种，`uRange` 覆盖三个区间，场景顺序按 `order`。

## 3. 状态管理
`_u`（物距）、`_screenX`（屏位置）、`_focused`（bool，|屏位置 − imageDistance| ≤ 容差）、`_answers`（三开关）、`_tier`、`_misses`。

## 4. 共通组件与接口
`LxButton`；`AnimationService`（现有）；题库 `ch05-observation-lens-image.json` 的物距与成像性质 `s4` 类题保留进 R10。

## 5. 单元测试
`lensImage`：u=3f、1.5f、0.5f 三点性质与器件；u=f 返回 null；`imageDistance` 数值；`_focused` 容差边界；数据每场景 `uRange` 不跨越 f 与 2f 以外的奇点；`testWidgets`：拖蜡烛、拖屏→对焦成功提示→三开关答对→出现器件名；答错有原因；readOnly 无三开关。

## 6. 不累七条
①5 场景可停；②一屏一光具座；③无计时；④同焦距连续 ≤3；⑤连错降档（对焦容差放宽、给「屏该往哪边挪」箭头）；⑥通过先肯定；⑦无社交。

## 7. 来源与许可证
玩法类型：对焦类（只借类型）；薄透镜公式通用；不新增依赖。
