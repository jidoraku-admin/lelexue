import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/identity/local_data_eraser.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('只清除该用户的进度、版本选择与待上传队列，其他用户不动', () async {
    SharedPreferences.setMockInitialValues({
      'lelexue.progress.math.u1.growth': 'a',
      'lelexue.progress.english.u1.english.read_along_score': 'b',
      'lelexue.progress.math.u10.growth': 'other-prefix',
      'lelexue.progress.math.u2.growth': 'other',
      'lelexue.progress.math.a%2Eb.growth': 'dotted-other',
      'lelexue.edition.u1|math': 'c',
      'lelexue.edition.u2|math': 'other',
      'english.feedback.queue': 'q',
      'english.analytics.pending': 'p',
      'english.dailyplan.v1': 'not-personal',
      'lelexue.session.token': 'keep',
    });
    final prefs = await SharedPreferences.getInstance();
    final removed = await LocalDataEraser(prefs).eraseUser(UserId('u1'));
    expect(removed, 5);
    expect(prefs.getKeys(), {
      'lelexue.progress.math.u10.growth',
      'lelexue.progress.math.u2.growth',
      'lelexue.progress.math.a%2Eb.growth',
      'lelexue.edition.u2|math',
      'english.dailyplan.v1',
      'lelexue.session.token',
    });
    expect(await LocalDataEraser(prefs).eraseUser(UserId('u1')), 0);
  });

  test('用户编号含点号时按编码后的段匹配', () async {
    SharedPreferences.setMockInitialValues({
      'lelexue.progress.math.a%2Eb.growth': 'x',
      'lelexue.progress.math.a.growth': 'other',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(await LocalDataEraser(prefs).eraseUser(UserId('a.b')), 1);
    expect(prefs.getKeys(), {'lelexue.progress.math.a.growth'});
  });
}
