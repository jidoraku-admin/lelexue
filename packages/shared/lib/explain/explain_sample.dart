/// 样例课（S-63-c）：只用于演示数据格式与测试，不属于任何一科教材（0003/0012）。
/// 片未出（videoPath 为空），播放器走文字兜底；各科真实数据放各科 assets。
library explain_sample;

const Map<String, dynamic> explainSampleManifest = {
  'schema': 1,
  'subject': 'sample',
  'lessons': [
    {
      'lessonId': 'sample.l1',
      'title': '样例：路程、速度与时间',
      'script': {
        'what': '速度表示单位时间走多远。',
        'why': '时间不变时，速度越大，走的路程越长。',
        'demo': '拖动速度，观察同样时间内路程的变化。',
      },
      'clips': [
        {
          'id': 'sample.l1.c1',
          'lessonId': 'sample.l1',
          'scriptPath': 'learn/sample.l1.script.md',
          'videoPath': '',
          'durationSec': 45,
        }
      ],
      'demo': {
        'template': 'drag_param',
        'data': {
          'label': '速度',
          'unit': ' 米/秒',
          'min': 1,
          'max': 10,
          'step': 1,
          'initial': 2,
          'readouts': [
            {'label': '10 秒走的路程', 'expr': 'x * 10', 'unit': ' 米'},
          ],
        },
      },
    },
  ],
};
