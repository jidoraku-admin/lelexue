# 英语成片来源（视频与字幕）

依据：`docs/architecture/shared/asset-production-pipeline.md` 第 9.4 节。视频和字幕不进仓库，测试期放在 jidoraku03 的 `D:\5.DevSpace\9.lelexue\films\en\`，清单里登记相对地址（`en/<文件名>`），由一处地址前缀（`StoryFilmConfig.baseUrl`）拼出播放地址。

- 来源：讲解片取 `讲解片/定稿总表-1226.md` 的定稿版，故事片取 `films/成片清单-1225.md` 的定稿版；超过体积上限的讲解片（8 MB）用 H.264 两遍编码重新压过（画面 1280×720 不缩，声音 AAC 单声道 64 kbps），压后抽帧放大核对小字仍清楚；没超的原样复制。
- 工具：讲解片由讲解片工具按分镜生成；故事片由私有库成片服务合成（不写型号、地址与密钥）。
- 字幕：WebVTT，与片子同名；按制作时的分段数据和实际配音时长算出，逐句与画面字幕一致，并逐帧核对换条时刻。成片画面已压字幕，播放器默认不显示外挂字幕（决定 0095）。
- 提示词与剧本：在制作机上的讲解片脚本与故事片剧本里，不含学生信息，不整段贴教材原文。
- 授权：自制（AI 生成，项目自有）。

| 文件名 | 类别 | 版本 | 时长（秒） | 大小（字节） | sha256 | 字幕文件 | 字幕条数 | 来源定稿版 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `en-u1-clip-01-a12b3e96-v3.mp4` | 讲解片 | v3 | 252.1 | 7623130 | `a12b3e96e527d2ac1cda8396eaaa1bc1eae99c3119012d8fe7d0dd4748b01a59` | `en-u1-clip-01-a12b3e96-v3.vtt`（4705 字节） | 74 | 英语-第一单元-新来的邻居-第三版 |
| `en-u1-clip-02-7e534256-v5.mp4` | 讲解片 | v5 | 91.6 | 3676676 | `7e534256f511c0308efec5a49b5840d57ce62f60e212bd5ca5953f96ec5e6889` | `en-u1-clip-02-7e534256-v5.vtt`（1860 字节） | 30 | 英语-第一单元-Reading time-Zip和Zoom交朋友-第五版 |
| `en-u1-clip-03-ece2fa00-v3.mp4` | 讲解片 | v3 | 197.21 | 5638912 | `ece2fa0022ee997957dfa646b81fa53fa94f8ac45c34b138bb2d308a4cd43e16` | `en-u1-clip-03-ece2fa00-v3.vtt`（2725 字节） | 46 | 英语-第一单元-字母AD发音与思维导图-第三版 |
| `en-u1-story-01-1c20b4b0-v5.mp4` | 故事片 | v5 | 63.21 | 9811152 | `1c20b4b06a3af3cdd5e6e0e8f9465515d22cd8b6d8d0077363abab8fe9f1032d` | `en-u1-story-01-1c20b4b0-v5.vtt`（702 字节） | 12 | en1合成-1228-I 返工定稿 v5（新来的邻居；片尾「去学第一课：How do we greet friends?」），原样复制 |
| `en-u2-clip-01-e5ecb841-v6.mp4` | 讲解片 | v6 | 359.2 | 7650842 | `e5ecb8412635ddca4036bf24972fdff433a5fdbd82d9b08161274527aa1eae0a` | `en-u2-clip-01-e5ecb841-v6.vtt`（5722 字节） | 94 | 英语-第二单元-照片墙上的空位-第六版 |
| `en-u2-clip-02-60f78ee0-v3.mp4` | 讲解片 | v3 | 114.5 | 3411911 | `60f78ee06c445c71a01ec3bb2a2af64150ab9dff7956a0e2ebce43d990c888fa` | `en-u2-clip-02-60f78ee0-v3.vtt`（1585 字节） | 23 | 英语-第二单元-Reading time-小家庭和大家庭-第三版 |
| `en-u2-story-01-ae76fcac-v7.mp4` | 故事片 | v7 | 72.17 | 8992321 | `ae76fcacdfbca1a8f56a7e7ffb215047bb2d72ca06a8669d07407170ce702c56` | `en-u2-story-01-ae76fcac-v7.vtt`（749 字节） | 12 | en2合成-1228-I 返工定稿 v7（照片墙上的空位；片尾「去学第一课：Who lives with you?」），原样复制 |
| `en-u3-clip-01-193a9a23-v5.mp4` | 讲解片 | v5 | 289.8 | 7961077 | `193a9a237fdbe0cefe88274e187b77b1b172ee907652fed4bc1c6f545fb91ff8` | `en-u3-clip-01-193a9a23-v5.vtt`（4911 字节） | 84 | 英语-第三单元-我们的动物朋友-第五版 |
| `en-u3-clip-02-e631cb3a-v3.mp4` | 讲解片 | v3 | 103.0 | 6144975 | `e631cb3a5578b76b16620677d38a85c417a3a12dc0939bb82eb80d862895e6f3` | `en-u3-clip-02-e631cb3a-v3.vtt`（1920 字节） | 31 | 英语-第三单元-Reading time-我们会唱歌-第三版 |
| `en-u3-story-01-af5b3596-v6.mp4` | 故事片 | v6 | 87.35 | 14548598 | `af5b3596420690a18ce812cc5a60853c8d5f6937823310dc6b22cf4216f34e6a` | `en-u3-story-01-af5b3596-v6.vtt`（890 字节） | 14 | en3合成-1228-A 返工定稿 v6（脚印是谁的；片尾「去学第一课：What pets do you know?」），原样复制 |
| `en-u4-clip-01-0b98108d-v4.mp4` | 讲解片 | v4 | 284.8 | 7858460 | `0b98108dcae18b9a5545ad808e96ce51dbfa70f9d6bfba1747e1e5487957c784` | `en-u4-clip-01-0b98108d-v4.vtt`（4813 字节） | 83 | 英语-第四单元-我们身边的植物-第四版 |
| `en-u4-clip-02-c9449dfa-v2.mp4` | 讲解片 | v2 | 121.0 | 4997786 | `c9449dfafec9de1f4de837d08bae742fd292662bea14eb13d569ddcb591ab061` | `en-u4-clip-02-c9449dfa-v2.vtt`（1761 字节） | 26 | 英语-第四单元-Reading time-苹果树的一年-第二版 |
| `en-u4-story-01-c4d3a542-v5.mp4` | 故事片 | v5 | 73.42 | 12629034 | `c4d3a542af3c90078cf1cde745594c0b9887814fb5277d78a290ab863a598232` | `en-u4-story-01-c4d3a542-v5.vtt`（833 字节） | 13 | en4合成-1228-A 返工定稿 v5（一粒不肯发芽的种子；片尾「去学第一课：Do you like apples?」），原样复制 |
| `en-u5-clip-01-f6d11ec8-v4.mp4` | 讲解片 | v4 | 315.54 | 7411435 | `f6d11ec875529790dffac8857bf051e37eac9e5892ef301363156f1065303244` | `en-u5-clip-01-f6d11ec8-v4.vtt`（5705 字节） | 101 | 英语-第五单元-多彩的世界-第四版 |
| `en-u5-clip-02-4298bb0b-v2.mp4` | 讲解片 | v2 | 97.8 | 4475724 | `4298bb0ba6b15add86db5e5ba4d197de8db4cea6fb1d2d7afb1d1742c5b69aa3` | `en-u5-clip-02-4298bb0b-v2.vtt`（1501 字节） | 24 | 英语-第五单元-Reading time-向日葵的颜色-第二版 |
| `en-u5-story-01-37bd5ccb-v6.mp4` | 故事片 | v6 | 72.23 | 11367437 | `37bd5ccbaaa77c206bcf9f7fa3d7c5d5d231eb7ede664a08149f21fc50ff7295` | `en-u5-story-01-37bd5ccb-v6.vtt`（767 字节） | 12 | en5合成-1228-A 返工定稿 v6（褪色的彩虹桥；片尾「去学第一课：What colours do you see?」），原样复制 |
| `en-u6-clip-01-554c9642-v6.mp4` | 讲解片 | v6 | 273.13 | 7653653 | `554c96420b22651d1ade0c275c75e0b5119dc8a5d8ad007f88e424f2861995f8` | `en-u6-clip-01-554c9642-v6.vtt`（5845 字节） | 108 | 英语-第六单元-有用的数字-第六版 |
| `en-u6-clip-02-c310e551-v2.mp4` | 讲解片 | v2 | 102.71 | 3807666 | `c310e55187dc81920ac2cf68c2202a9bb1a0fa548c4e175c1709e679d5acbbc2` | `en-u6-clip-02-c310e551-v2.vtt`（2007 字节） | 34 | 英语-第六单元-Reading time-六的几种写法-第二版 |
| `en-u6-story-01-32e9d43b-v2.mp4` | 故事片 | v2 | 63.67 | 9805982 | `32e9d43b07070e11b0e53f02f78fa727ffb01aac578011f5783781a4b320c1a6` | `en-u6-story-01-32e9d43b-v2.vtt`（641 字节） | 10 | en6合成-1228-A 返工定稿 v2（集市上的十盏灯；片尾「去学第一课：When do we use numbers?」），原样复制 |
| `en-u7-clip-01-816b8c87-v6.mp4` | 讲解片 | v6 | 264.4 | 7658783 | `816b8c87ee8a82fa73add9bf24c418ff32c0673ee110a215d0edb331e14bad96` | `en-u7-clip-01-816b8c87-v6.vtt`（5200 字节） | 94 | 英语-复习单元-Being a good guest-第六版 |
