# R1 六个模板的公共接口（先于 R2–R12）

依据：`../assessment.md` R1、`docs/planning/round2-play-and-explain-2026-12-21.md` §3.5（0082：新增一课只改数据）。通用约定见 [README.md](README.md)。

## 1. 公共骨架
所有模板共享下列约定，使「练习版」与「只读学习版」同一份代码、同一份数据。

```dart
// lib/templates/template_common.dart
enum TemplateMode { practice, readOnly }          // readOnly：嵌入学习屏，不判定、不回调成果

class TemplateResult {                             // 一次「做成了」的结果，只含非个人信息
  const TemplateResult({required this.templateId, required this.sceneId, required this.hit, this.misses = 0});
  final String templateId;   // 't1' ~ 't6'
  final String sceneId;      // 数据文件里的场景 id
  final bool hit;
  final int misses;          // 本场景连续没做成的次数，用于自动降档（0081 第⑤条）
}

typedef TemplateDone = void Function(TemplateResult r);

abstract class TemplateData {                      // 每个模板各自实现 fromJson
  String get id;
  Map<String, String> get texts;                   // 文案键表，缺键抛 FormatException
}

/// 连续没做成 2 次降一档（与 tierAfterMisses 同口径），降档时返回提示文案键。
int tierAfterMissesGeneric(int tier, int misses, {int minTier = 0});
```

页面构造统一形如 `XxxPage({super.key, this.sceneId, this.mode = TemplateMode.practice, this.onDone, this.source})`，`source` 为测试注入的 JSON 文本。

## 2. 六个模板

| 模板 | 页面类 | 数据类 | 纯逻辑文件 | 数据字段（场景数组 `scenes[]` 每项） |
| --- | --- | --- | --- | --- |
| T1 可调参数观察 | `T1ParamPage` | `T1Data` | `t1_logic.dart`：`double evalParam(T1Scene s, Map<String,double> p)`、`bool t1Hit(T1Scene s, Map<String,double> p)` | `id`、`params[{key,label,min,max,step,unit}]`、`goal{expr,lo,hi}`、`painter`（已登记的画法名）、`explain` |
| T2 光路搭建 | `T2LightPathPage` | `T2Data` | `t2_optics.dart`：`List<Segment> traceRay(Ray r, List<Element> els)`、`Image? lensImage(double f, double u)`、`double reflectAngle(double inc)`、`double refractAngle(double inc, double n1, double n2)` | `id`、`source{x,y,angle}`、`elements[{type:mirror/lens/prism/medium,x,y,angle,f,n,draggable}]`、`target{x,y,r}`、`goalType:hit/image` |
| T3 量具读数台 | `T3GaugePage` | `T3Data` | `t3_gauge.dart`：`double gaugeReading(GaugeSpec g, double objPos)`、`bool gaugeCorrect(GaugeSpec g, double answer, double truth)` | `id`、`gauge{kind:ruler/thermometer/balance/cylinder,min,max,division,unit}`、`object{value}`、`tolerance`、`readoutMode:type/auto` |
| T4 过程曲线 | `T4CurvePage` | `T4Data` | `t4_curve.dart`：`List<CurvePoint> simulateHeating(Substance s, List<double> powerSeq, double dt)`、`bool plateauFound(List<CurvePoint> c)` | `id`、`substance{name,meltPoint,boilPoint,crystalline,specificHeat,mass}`、`powerLevels[]`、`goal{plateauAt,askReason}` |
| T5 搭建装配 | `T5BuildPage`（包 `DragBuildView`） | `DragBuildConfig`（现有，见 `shared/game_kit/engines.dart`） | 用现有 `DragBuildEngine` | 现有 ch02/03/05 工坊数据格式不变 |
| T6 称量与量筒 | `T6WeighPage` | `T6Data` | `t6_weigh.dart`：`double balanceMass(List<double> weights, double rider)`、`double cylinderRise(double v0, double v1)`、`double density(double massG, double volCm3)` | `id`、`items[{name,massG,volCm3}]`、`weightSet[]`、`cylinder{maxMl,division}`、`goal{ask:mass/volume/density}` |

约束：
- 每个模板**只有**一个页面类、一个数据解析函数 `parseTxData(String)`，缺键/越界抛 `FormatException`。
- 画法（`painter`）是模板内的已登记枚举，**新增场景不新增 Dart 类**；确要新画法才改代码，并在 PR 说明理由。
- 单位统一国际单位，数据里写 `unit` 仅作显示；长度 cm、质量 g、体积 cm³（= mL）、温度 ℃，换算在逻辑文件里做并测试。

## 3. 只读学习版
`mode: TemplateMode.readOnly`：隐藏提交/判定按钮，保留拖动与滑杆，右侧一行 `explain` 文案随参数变化；`onDone` 永不调用。R0 的注册表用 `pageKind: t1_param / t2_light / t3_gauge / t4_curve / t5_build / t6_weigh` 引用。

## 4. 必须带的单元测试（每个模板各一份，`test/templates/tN_*_test.dart`）
数据解析与缺键；纯逻辑边界（T2 反射/折射角、T3 容差、T4 平台识别、T6 密度）；`testWidgets` 流程（打开→操作→命中文案→再试）；readOnly 下 `onDone` 零调用；连续两次未命中自动降档。

## 5. 不累七条
由每个模板的页面统一满足：无计时、无扣血、失败可撤回、同类场景连续不超过 3 个（场景序列由数据 `order` 控制，测试校验）、连续错降档、通过先肯定。

## 6. 来源与许可证
自写 `CustomPainter`；光线追迹用标准几何光学公式（反射定律、斯涅尔定律、薄透镜公式），不引用第三方源码；不新增依赖。
