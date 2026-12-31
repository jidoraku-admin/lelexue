// 英语考试成绩与「还需再练」知识点同步的接入（决定 0099）。
// 总开关 LELEXUE_EXAM_SYNC 缺省关闭；法务复核前不对真实学生启用。编解码与合并都在共通 exam_sync.dart。
import 'package:http/http.dart' as http;
import 'package:shared/core/core.dart';
import 'package:shared/exam.dart';
import 'package:shared/progress/progress_store.dart';

import '../domain/http_analytics_transport.dart';

ExamSync? createEnglishExamSync({
  required ProgressStorage storage,
  required UserId userId,
  required String bookId,
  String? Function()? sessionToken,
  Future<String?> Function(String? failed)? renewToken,
  String? baseUrl,
  http.Client? client,
}) {
  final c = client ?? http.Client();
  return createExamSync(
    storage: storage,
    subject: SubjectCode.english,
    userId: userId,
    bookId: bookId,
    baseUrl: parseDataPlatformBaseUrl(baseUrl ?? dataPlatformBaseUrlFromEnv),
    sessionToken: sessionToken,
    renewToken: renewToken,
    bookScopedKeys: false, // 整场流程沿用不带册的旧键
    syncWeak: false, // 本科流程不记「还需再练」
    http: (method, uri, headers, body) async {
      final req = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) req.body = body;
      final res = await http.Response.fromStream(await c.send(req).timeout(const Duration(seconds: 8)));
      return (status: res.statusCode, body: res.body);
    },
  );
}
