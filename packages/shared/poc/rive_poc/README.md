# rive_poc

S-11-b Rive 灯灯状态机 PoC（决定 0023 第 2、4 条，issue #841）。独立工程，不改变 `packages/shared` 的依赖。结论汇总见 #23（S-11-d）。

- `lib/lamp.dart`：灯灯四态（待机、提示、鼓励、答错）与状态机；`LampRive` 用 Rive 加载素材，失败时回退占位。
- 素材约定：`assets/lamp.riv` 需含状态机，输入名为 idle、hint、cheer、wrong。素材须在 Rive 编辑器制作，本 PoC 未提供，故「Rive 实际渲染与四态切换」未验证。
- 已验证：Web 构建通过、单元测试通过；Android debug 构建通过（issue #1715：`flutter create --platforms=android .` 生成平台目录后 `flutter build apk --debug`，耗时约 225 秒，apk 181650616 字节；平台目录为生成物，未入库）。未验证：iOS 构建、帧率、含素材的渲染。
