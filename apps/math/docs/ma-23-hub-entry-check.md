# MA-23 hub P2 入口核对记录（数学-33，Refs #3 #955 #191）

【开发｜数学｜#3】2026-12-05

## 核对范围
k004–k006（P2）能否从 hub 进入第 1 单元并完整走完；入口接收 UserId（S-18-d，#850 已合并）。

## 结论：通过
| 核对项 | 证据 |
| --- | --- |
| hub 注册表 math 入口构建 MathEntry 并传入 UserId | apps/hub/test/hub_test.dart（hub 17 项测试通过） |
| 入口可依次走到 k004–k006 并完成单元 | apps/math/test/entry_test.dart「从入口可依次走到 k004–k006 并完成单元」 |
| hub 按包路径读取第 1 单元资源（#191 修正） | apps/math/test/entry_test.dart「hub 入口按包路径读取第 1 单元资源」 |

#191 指派的入口问题（资源路径）已由 #215 修正并有测试覆盖；本核对无新增缺口，#191 保持 stage:acceptance，由总监在测试阶段验收。
