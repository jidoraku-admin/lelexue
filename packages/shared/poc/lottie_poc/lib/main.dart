import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'effect.dart';

/// 最小 Lottie 动画：一个方块在 1 秒内放大（60 帧）。
const String minimalLottie = '{"v":"5.7.0","fr":60,"ip":0,"op":60,"w":100,"h":100,'
    '"nm":"poc","ddd":0,"assets":[],"layers":[{"ddd":0,"ind":1,"ty":4,"nm":"box",'
    '"sr":1,"ks":{"o":{"a":0,"k":100},"r":{"a":0,"k":0},"p":{"a":0,"k":[50,50,0]},'
    '"a":{"a":0,"k":[0,0,0]},"s":{"a":1,"k":[{"t":0,"s":[0,0,100],"e":[100,100,100],'
    '"i":{"x":[0.5],"y":[1]},"o":{"x":[0.5],"y":[0]}},{"t":60,"s":[100,100,100]}]}},'
    '"ao":0,"shapes":[{"ty":"rc","d":1,"s":{"a":0,"k":[40,40]},"p":{"a":0,"k":[0,0]},'
    '"r":{"a":0,"k":4}},{"ty":"fl","c":{"a":0,"k":[1,0.7,0.1,1]},"o":{"a":0,"k":100}}],'
    '"ip":0,"op":60,"st":0,"bm":0}]}';

void main() => runApp(const PocApp());

class PocApp extends StatelessWidget {
  const PocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: OneShotEffect(bytes: utf8.encode(minimalLottie)),
          ),
        ),
      ),
    );
  }
}
