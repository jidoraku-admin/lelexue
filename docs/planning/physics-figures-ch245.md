# 物理第 2、4、5 章「学」页配图：课本依据与做法（PH-IN-218）

2026-12-30。约定见 `physics-code-figure-conventions.md`。图的代码在 `apps/physics/lib/learn/figures/`（`fig_core.dart` 画布与画笔、`fig_geom.dart` 纯计算、`fig_ch02/04/05.dart` 各章画法、`chNN_figures.dart` 登记）。数值测试在 `apps/physics/test/learn_figures_ch245_test.dart`。

依据说明：只用人教版八年级上册物理各节的定性结论与公式（与对应 `learn/chNN.json` 的文字一致），图上不出现课本没有的数值关系。本文不抄课本原文；教材页码需对照 PEP 原书核，云端没有教材 PDF，页码未在此核对（留给有教材的一方）。

## 第 2 章 声现象
| 图（登记键） | 用在 | 依据（课本结论） | 计算 |
|---|---|---|---|
| ch02_drum | 2.1 现象 | 声音由物体振动产生，鼓面振动米粒跳起，停手不再跳 | — |
| ch02_bell | 2.1 卡片、要点 | 声音靠介质传播，真空不能传声（抽气罩里闹钟声越来越小） | — |
| ch02_echo | 2.1 回声测距 | s = v×t÷2；15 ℃空气 340 m/s，例题 t = 2 s → 340 m | `echoDistance` |
| ch02_moon | 2.1 小检查 | 月球没有空气，真空不能传声（图只画场景，不写答案） | — |
| ch02_strings | 2.2 现象 | 粗弦低沉、细弦尖细：频率决定音调 | — |
| ch02_wave_both | 2.2 卡片、要点 | 频率＝每秒振动次数，决定音调；振幅决定响度 | `waveY`、`cyclesIn` |
| ch02_wave_amp | 2.2 小检查 | 振幅不同的两列波（只标「振幅小/大」，不标响度） | `waveY` |
| ch02_bat / sonar / sonar_ask | 2.3 | 回声定位；声呐测深用海水声速约 1500 m/s，4 s → 3000 m；小检查版不画水深 | `echoDistance` |
| ch02_noise / db / route_scene / routes | 2.4 | 噪声；分贝；不超过 90/70/50 dB；三条控制途径；小检查版不标哪一类 | — |
| ch02_box | 2.5 | 隔音方案：材料、前后对比分贝数检验 | — |

## 第 4 章 光现象
| 图 | 用在 | 依据 | 计算 |
|---|---|---|---|
| ch04_beam / boards / shadow / pinhole / ray / setup | 4.1 | 光在同种均匀介质中沿直线传播；影子、小孔成像；光线是模型 | `shadowTopHeight`、`pinholeImageHeight` |
| ch04_ref_scene / angle / angle30 / diffuse | 4.2 | 反射角等于入射角，三线共面；镜面反射与漫反射；小检查 30° 版不画反射光线 | `reflectionRays` |
| ch04_mir_scene / distance / ask | 4.3 | 像与物等大、等距、虚像；小检查版不画像 | `mirrorImageX`、`mirrorReflectionPointY` |
| ch04_rf_chop / ray / ask | 4.4 | 斜射入水，折射角小于入射角（只画定性结论，不标角度数值）；水池变浅 | `refractAngle`、`apparentDepth`、`refractionPointX` |
| ch04_ds_rainbow / prism | 4.5 | 白光分解为红橙黄绿蓝靛紫；紫光偏折最多 | `prismSpectrum`（折射率取 n = 1.5046 + 0.0042/λ²） |

示意处理：三棱镜的色散角真实只有约 1～2°，图中把各色相对平均方向的偏离统一放大 14 倍，仅为看得见，顺序与偏折大小的先后与计算一致。4.3 潜望镜屏、4.5 三原色小检查屏原图不对题，去掉旧图，未补新图。

## 第 5 章 透镜及其应用
| 图 | 用在 | 依据 | 计算 |
|---|---|---|---|
| ch05_lens_scene / concept / axis / ask | 5.1 | 凸透镜会聚、凹透镜发散；主光轴、光心，过光心的光线方向不变 | `parallelRayHeightAfter` |
| ch05_rows_trio / image_far / image_near_ask | 5.2 | 照相机倒立缩小实像、投影仪倒立放大实像、放大镜正立放大虚像；实像在异侧、虚像在同侧 | `lensImageKind`、`lensImagePoint` |
| ch05_rows_move / rows_move_ask | 5.3 | 物距越大，实像越小；焦点内成虚像 | `lensImageDistance`（1/u+1/v=1/f） |
| ch05_eye_myopia / both / acc / ask | 5.4 | 近视像在视网膜前，凹透镜矫正；远视像在后，凸透镜矫正；看近处晶状体变厚 | `eyeCondition`、`correctionLensFocal`、`eyeFocalForObject` |
| ch05_tele | 5.5 | 物镜成缩小的像，目镜再放大，视角变大（页码索引：书内 p.131「视角；简易望远镜设计（放大倍率、透镜选择）」）。放大倍率的具体公式与「取 2～3 倍」在页码索引里查不到原文，**待核**，图与学页卡片已先去掉 | `telescopeExitAngleDeg` |

三条特殊光线（平行于主光轴、过光心、过焦点）按薄透镜近轴公式画，三线交于像点由测试保证。

## 替换范围
三章 JSON 里原先指向 `art/chNN.svg` 的屏全部换成 `code:` 图；换图的屏同时删去原来的抽象 `visual`（约定如此）。`sim` 屏（交互演示）未动，只有 4.1 第 2 屏（几块挡板，原来只有文字）在演示上方加了静态图。

## 可拖版（动手试）
以下五屏的图换成可拖版，同一套画图函数，用滑块或选项改参数：4.2 第 2 屏（入射角 10°～80°，步长 5°）、4.4 第 2 屏（入射角，折射角按 n=1.33 算「约 N°」，只作示意）、4.3 第 2 屏（物距）、5.3 第 2 屏（物距 5～45 对焦距 10，分三种成像区）、2.2 第 2 屏（频率滑块＋振幅三档）。滑块组件用 `ch01_fig_kit.dart` 的 `FigPlayer`，主题色由 `learn_code_figure.dart` 统一套。反射拖动图的角度只在图里写字母 i、r，数值写在镜面下方两角，不压光线。
