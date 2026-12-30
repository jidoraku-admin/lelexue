# 单字读音录音：来源与许可

- 来源：GitHub hugolpz/audio-cmn（https://github.com/hugolpz/audio-cmn），带调音节录音（`64k/syllabs/`），朗读者 Chen Wang。
- 另有同库 `hsk/` 目录（Yue Tan 朗读，同为 CC BY-SA 4.0，署名：Audio-CMN (CCBYSA-4.0, 2015), Yue Tan, Nicolas Vion, Hugo Pierre Lopez）：音节录音对不上的 6 个（ba4 cai3 jiu4 luo4 nao4 kui4）改用其中单字或词语录音（kui4 由词语切出一个音节）；wa1、er3 也试过，识别仍未命中，未启用。
- 许可：CC BY-SA 4.0（署名—相同方式共享）。原仓库 README 的许可说明原文：
  「Audio-CMN (CCBYSA-4.0, 2015), Chen Wang, Hugo Pierre Lopez.」使用时「项目应包含完整引用」，可在「关于」页等处清楚显示。
- 署名（应用「关于/版权」页须显示）：Audio-CMN (CC BY-SA 4.0, 2015), Chen Wang, Hugo Pierre Lopez. https://github.com/hugolpz/audio-cmn

## 我们做过的处理（相同方式共享要求注明改动）
1. 去掉前后静音（阈值 −45 dB），前加 0.12 秒、后留 0.12 秒静音。
2. 统一音量：平均响度调到约 −20 dB，峰值不超过 −1.5 dB。
3. 转成 24 kHz 单声道 mp3（约 48 kbps）。
4. 轻声「匙」（钥匙 yào shi）用同库词语录音 `hsk/cmn-钥匙.mp3` 代替。
未改变音色、语速和内容。

## 待办（正式上线前，法务）
「相同方式共享」对应用整体的影响（音频随应用打包发行是否构成改编）须法务确认；测试站先用。
不使用 davinfifield/mp3-chinese-pinyin-sound：虽为 Unlicense，但录音者与授权来源不明。

## 补充（2026-12-31）：10 个音节来自私有库配音
原先停用的 ao4 bei0 bi4 er3 ju4 liao4 ou3 pin2 wa1 wang1，音源库没有可用录音，改用私有 AI 库配音（vivian 音色，整词或叠读后截取该字，前后各留 0.1 秒、响度约 −20 dB、24 kHz 单声道 mp3）。这些文件不是 Audio-CMN 录音，不适用上面的署名条款；pu2 仍是 Audio-CMN 录音。11 个音节全部**未经真人听过**，其中 er3、bei0 最需要听。
