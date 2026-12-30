/// 按册读取考试配置（决定 0096/0097，S-82-d）。
/// 各科只提供「按版本＋册取 spec JSON」这一个函数；换版本、换册只换数据，代码不动。
library exam_spec_source;

import 'exam_models.dart';
import 'exam_spec_codec.dart';

abstract interface class ExamSpecSource {
  Future<ExamSpec> load({required String editionId, required String volume});
}

/// 由各科给的读取函数（资源或网络）解析成 [ExamSpec]；
/// 文件里的 editionId、volume 必须与请求一致，防止把别的册的数据放错位置还照常开考。
class JsonExamSpecSource implements ExamSpecSource {
  JsonExamSpecSource(this.read);

  final Future<String> Function(String editionId, String volume) read;

  @override
  Future<ExamSpec> load({required String editionId, required String volume}) async {
    final spec = parseExamSpec(await read(editionId, volume));
    if (spec.editionId != editionId || spec.volume != volume) {
      throw FormatException(
          '考试配置与请求不符：要 $editionId/$volume，文件是 ${spec.editionId}/${spec.volume}');
    }
    return spec;
  }
}
