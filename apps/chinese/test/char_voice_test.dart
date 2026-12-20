import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/char_voice.dart';

void main() {
  test('读音文件名为码位十六进制', () {
    expect(CharVoice.fileName('绒'), '7ed2.mp3');
    expect(CharVoice.fileName('扬'), '626c.mp3');
  });

  test('读音未入库时 ready 为 false，play 静默返回', () async {
    expect(CharVoice.ready, isFalse);
    await CharVoice().play('绒');
  });
}
