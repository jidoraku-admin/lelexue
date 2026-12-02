// 第一章 Boss「机械运动综合挑战」题目（原创）。
//
// 覆盖 P1–P4 的概念、计算与图像。每个知识点有 2 道 Boss 题与 1 道备用题（补救用）。
// 教材依据：人教版八年级上册第一章 p.24–p.29（参照物、速度、匀速与变速、刻度尺读数）。
// 情境、数据与选项为原创，不入库教材原文。
import 'ch01_boss_logic.dart';

/// Boss 正式题（共 8 题，每题答对造成 1 点伤害）。
const List<BossQuestion> ch01BossQuestions = [
  BossQuestion(
    '用分度值为 1 mm 的刻度尺测量一支铅笔，下列记录中正确的是？',
    point: BossPoint.p1,
    options: ['7.5 cm', '7.52 cm', '7.520 cm', '7.52 mm'],
    correctIndex: 1,
    explanation: '分度值为 1 mm 时，估读到 0.1 mm，记作 7.52 cm，最后一位 2 是估读值。',
  ),
  BossQuestion(
    '小车 5 s 内通过的路程是 2 m，它在这段时间内的平均速度是多少？',
    point: BossPoint.p2,
    options: ['0.4 m/s', '2.5 m/s', '10 m/s', '0.4 km/h'],
    correctIndex: 0,
    explanation: '平均速度 = 路程 ÷ 时间 = 2 m ÷ 5 s = 0.4 m/s。',
  ),
  BossQuestion(
    '某次实验得到小车的路程-时间图像是一条过原点的直线。小车做的是？',
    point: BossPoint.p3,
    options: ['匀速直线运动', '变速直线运动'],
    correctIndex: 0,
    explanation: '过原点的直线说明相同时间内路程相等，是匀速直线运动。',
  ),
  BossQuestion(
    '以行驶的公交车为参照物，坐在车上的乘客是？',
    point: BossPoint.p4,
    options: ['运动的', '静止的'],
    correctIndex: 1,
    explanation: '乘客与公交车之间的位置没有改变，以公交车为参照物，乘客是静止的。',
  ),
  BossQuestion(
    '用分度值为 1 mm 的刻度尺测量一物体，记录为 3.56 cm。其中哪一位是估读值？',
    point: BossPoint.p1,
    options: ['3（cm）', '5（0.1 cm）', '6（0.01 cm）'],
    correctIndex: 2,
    explanation: '分度值为 1 mm（0.1 cm）时，前三位 3.5 cm 是准确值，最后一位 6 是估读值。',
  ),
  BossQuestion(
    '小车从甲点到乙点用时 20 s，路程为 1.5 m，平均速度是？',
    point: BossPoint.p2,
    options: ['0.075 m/s', '13.3 m/s', '30 m/s', '0.75 m/s'],
    correctIndex: 0,
    explanation: '1.5 m ÷ 20 s = 0.075 m/s。',
  ),
  BossQuestion(
    '小车每隔 1 s 记录一次路程：0、1、3、6、10 m。小车做的是？',
    point: BossPoint.p3,
    options: ['匀速直线运动', '变速直线运动'],
    correctIndex: 1,
    explanation: '相邻 1 s 内的路程依次为 1 m、2 m、3 m、4 m，不相等，所以是变速运动。',
  ),
  BossQuestion(
    '甲、乙两车并排向东匀速行驶，速度相同。以甲车为参照物，乙车是？',
    point: BossPoint.p4,
    options: ['向东运动', '向西运动', '静止的'],
    correctIndex: 2,
    explanation: '两车速度和方向都相同，相对位置不变，以甲车为参照物，乙车是静止的。',
  ),
];

/// 补救用备用题：每个知识点一道，与正式题不重复。
const Map<BossPoint, BossQuestion> ch01BossReserve = {
  BossPoint.p1: BossQuestion(
    '某刻度尺测量值记为 12.3 cm，它的分度值是？',
    point: BossPoint.p1,
    options: ['1 cm', '1 mm', '0.01 cm', '1 m'],
    correctIndex: 1,
    explanation: '最后一位 3 是估读值，位于 0.1 cm（即 1 mm）位，所以分度值是 1 mm。',
  ),
  BossPoint.p2: BossQuestion(
    '同一段路程，所用时间越短，平均速度越？',
    point: BossPoint.p2,
    options: ['小', '大', '不变', '无法判断'],
    correctIndex: 1,
    explanation: '平均速度等于路程除以时间，路程相同时，时间越短，速度越大。',
  ),
  BossPoint.p3: BossQuestion(
    '小车每隔 2 s 记录一次路程：0、3、6、9、12 m。它的路程-时间图像是？',
    point: BossPoint.p3,
    options: ['一条过原点的直线', '一条水平直线', '一条向上弯曲的曲线', '无法判断'],
    correctIndex: 0,
    explanation: '相同时间内路程都是 3 m，是匀速直线运动，图像为过原点的直线；水平直线表示静止。',
  ),
  BossPoint.p4: BossQuestion(
    '以路边的树为参照物，行驶的汽车是？',
    point: BossPoint.p4,
    options: ['静止的', '运动的'],
    correctIndex: 1,
    explanation: '汽车与路边的树之间的位置不断改变，以树为参照物，汽车是运动的。',
  ),
};
