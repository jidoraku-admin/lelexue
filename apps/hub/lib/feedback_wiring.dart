// 把真实的反馈客户端装进五科（此前五科一直是假客户端：提交后显示「已收到」，其实没有发出去）。
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:lelexue_chemistry/slices/report_entry.dart'
    show chemistryFeedbackClient;
import 'package:lelexue_chinese/feedback_entry.dart' show chineseFeedbackClient;
import 'package:lelexue_english/feedback_entry.dart' show englishFeedbackClient;
import 'package:lelexue_math/feedback/math_feedback.dart' show MathFeedback;
import 'package:lelexue_physics/feedback_entry.dart' show physicsFeedbackClient;
import 'package:shared/feedback/feedback.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth.dart';

/// 反馈接口所在的服务地址：[identityBaseUrl] 去掉末尾的 `/api/identity`（客户端会自己补上整段路径）。
/// 相对地址按页面所在站点解析。
Uri feedbackBaseUri(String identityBaseUrl, {Uri? page}) {
  final u = (page ?? Uri.base).resolve(identityBaseUrl);
  var path = u.path;
  if (path.endsWith('/')) path = path.substring(0, path.length - 1);
  if (path.endsWith('/api/identity')) {
    path = path.substring(0, path.length - '/api/identity'.length);
  }
  return Uri(scheme: u.scheme, host: u.host, port: u.hasPort ? u.port : null, path: path);
}

/// 没发出去的反馈存在本机 SharedPreferences（按账号分开）。
class PrefsFeedbackOutbox implements FeedbackOutbox {
  static String _key(String owner) => 'lelexue.feedback.outbox.$owner';

  @override
  Future<List<String>> read(String owner) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return List.of(p.getStringList(_key(owner)) ?? const []);
  }

  @override
  Future<void> write(String owner, List<String> items) async {
    final p = await SharedPreferences.getInstance();
    if (items.isEmpty) {
      await p.remove(_key(owner));
    } else {
      await p.setStringList(_key(owner), items);
    }
  }
}

/// 生产用反馈客户端：会话令牌取自当前登录状态；没登录时提交返回失败（界面提示重试）。
IdentityFeedbackClient buildFeedbackClient(
  AuthController auth,
  String identityBaseUrl, {
  http.Client? client,
  Uri? page,
  FeedbackOutbox? outbox,
}) {
  final c = client ?? http.Client();
  return IdentityFeedbackClient(
    baseUrl: feedbackBaseUri(identityBaseUrl, page: page),
    sessionToken: () => auth.session?.sessionToken,
    outbox: outbox ?? PrefsFeedbackOutbox(),
    owner: () => auth.userId?.value,
    httpPost: (uri, headers, body) async {
      final r = await c
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 15));
      return (status: r.statusCode, body: r.body);
    },
  );
}

/// 构建时写入的网站版本（build-web.ps1 传 git 短哈希）；没传时记为 dev。
const String kAppVersion = String.fromEnvironment('LELEXUE_APP_VERSION', defaultValue: 'dev');

/// 提交前给每条反馈补上网站版本（各科的上下文都没带，表单又没有文字框，只能靠这些字段定位问题）。
class VersionedFeedbackClient implements FeedbackClient {
  VersionedFeedbackClient(this.inner, {this.version = kAppVersion});
  final FeedbackClient inner;
  final String version;

  @override
  Future<FeedbackResult> submit(FeedbackSubmission s) {
    final c = s.context;
    if ((c.appVersion ?? '').isNotEmpty) return inner.submit(s);
    final withVersion = FeedbackContext(
      subject: c.subject,
      targetKind: c.targetKind,
      targetId: c.targetId,
      unit: c.unit,
      lesson: c.lesson,
      positionSec: c.positionSec,
      sceneId: c.sceneId,
      recentOps: c.recentOps,
      elements: c.elements,
      answerCandidates: c.answerCandidates,
      appVersion: version,
    );
    return inner.submit(FeedbackSubmission(
      role: s.role,
      context: withVersion,
      type: s.type,
      wrongTarget: s.wrongTarget,
      wrongKind: s.wrongKind,
      expected: s.expected,
      textbookPage: s.textbookPage,
      reasons: s.reasons,
      rating: s.rating,
      text: s.text,
    ));
  }
}

/// 启动时调用一次：五科的「报告问题」「评价」都走同一个客户端。
void installFeedbackClients(FeedbackClient raw, {bool autoFlush = true}) {
  final client = VersionedFeedbackClient(raw);
  final r = raw;
  if (autoFlush && r is IdentityFeedbackClient) {
    // 没发出去的反馈：启动时、之后每分钟重发一次（没登录或没有存货时什么都不做）。
    unawaited(r.flush());
    Timer.periodic(const Duration(seconds: 60), (_) => unawaited(r.flush()));
  }
  englishFeedbackClient = client;
  MathFeedback.client = client;
  chineseFeedbackClient = client;
  physicsFeedbackClient = client;
  chemistryFeedbackClient = client;
}
