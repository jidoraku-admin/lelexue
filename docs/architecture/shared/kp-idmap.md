# 知识点编码映射（kp-idmap，总监 2026-12-30）

kp-map（对教材的清单）与服务端、掌握记录用的知识点编码不是同一套。统一做法：**服务端编码为准**，每册一份映射文件，五科格式相同，单元考试和每课掌握闭环（mastery-loop.md）都只用服务端编码。

## 现状（代码核对）
- 数学：kp-map 的点本来就是 `math.g3.v1.uNN.kNNN`，无需映射；缺口点续编。
- 英语：kp-map `en.g3a.uNN.<part>.<slug>` ↔ 服务端 `english.g3.v1.uNN.kNNN`。
- 化学：kp-map `KP-001…` ↔ `chemistry.g9.v1.uNN.kNNN`。
- 物理：kp-map 教材序号 `ref`（如 1.1.1）↔ `physics.g8.v1.uNN.kNNN`（growth.dart 的 p1～p9→k 是装备用的另一种对应，不等于教材点）。
- 语文：kp-map 以教材条目→productIds 为主，没有点编码；先给每个点编号再映射。

## 格式
`docs/data/<科>-<版本册>-kp-idmap.json`：
`{"subject":"english","edition":"pep-g3a","map":[{"mapId":"en.g3a.u01.a.hello-hi","serviceId":"english.g3.v1.u01.k001","class":"A"}]}`
- 一对一：mapId、serviceId 各自唯一；核心（A 类）点不合并。
- kp-map 里新增而服务端没有的点，在该单元已有最大 k 序号之后续编，不占旧号。

## 运行时放哪里
App 运行时读不到 docs/data。各科把同一份文件复制到自己的 assets（如 `apps/english/assets/data/pep/kp-idmap.json`）并登记进 pubspec.yaml；docs/data 里的是源文件，assets 里的是副本，两份必须逐字节一致。

## 检查
`python3 scripts/kpmap/check_kp_idmap.py <docs/data 映射> --kpmap <kp-map> --runtime <assets 副本>`：格式、唯一性、kp-map 完整性、副本一致。英语、数学、化学、物理已支持，语文先编号。
WBS：EN-T-840、C-IN-310、PH-IN-210、CH-240（均登记线程认领）。
