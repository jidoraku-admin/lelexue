// 概念动画 K3 参照物占位镜头表（PH-104-c，Refs #5 #1476）。
// 占位（决定 0052）：矩形、文字标注，不含 Lottie/Rive。
// 依据 docs/product/physics-ch1-storyboard-k3.md（PH-116-b3）；不含相对速度与参照物便利性讨论。
import '../lamp/lamp_mascot.dart';
import '../story/race_story.dart';

const k3ReferenceSegment = StorySegment('K3', '参照物', 'P4', [
  StoryShot('K3-S0', 6, '轨道、观光车与树淡入；车匀速向右，乘客坐在车里', '车里的乘客，是在动还是没动？', LampState.idle),
  StoryShot('K3-S1', 8, '「参照物」三字缓入，虚线框圈住座位', '判断动不动，先选一个标准，它叫参照物。', LampState.hint),
  StoryShot('K3-S2', 12, '视角淡变到车内：座位与乘客位置不变，树向左移；结论卡：以座位为参照物，乘客静止', '以座位为参照物，乘客的位置没变，他是静止的。', LampState.hint),
  StoryShot('K3-S3', 12, '视角淡变到站台：树不动，乘客随车向右移；结论卡：以树为参照物，乘客运动', '以树为参照物，乘客的位置在变，他是运动的。', LampState.hint),
  StoryShot('K3-S4', 8, '两张结论卡并排静态出现；口诀卡：说结论要带参照物', '同一个人，参照物不同，结论可以不同。说结论别忘了说参照物。', LampState.hint),
  StoryShot('K3-END', 4, '按钮：去选参照物', '记住：先选参照物，再说动不动。', LampState.cheer),
]);
