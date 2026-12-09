# lottie_poc

S-11-c Lottie 一次性特效 PoC（决定 0023 第 3、4 条，issue #757）。独立工程，不改变 `packages/shared` 的依赖。结论汇总见 #23（S-11-d）。

Android debug 构建补测（2026-12-09，head c4994bff）：flutter analyze 无问题；flutter test 2 项通过；flutter build apk --debug 成功（约 203 秒，app-debug.apk 159402647 字节；android 目录为 flutter create 生成物，未入库）。iOS 构建与帧率仍未测。
