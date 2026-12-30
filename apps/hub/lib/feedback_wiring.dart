// 把真实的反馈客户端装进五科（此前五科一直是假客户端：提交后显示「已收到」，其实没有发出去）。
import 'package:http/http.dart' as http;
import 'package:lelexue_chemistry/slices/report_entry.dart'
    show chemistryFeedbackClient;
import 'package:lelexue_chinese/feedback_entry.dart' show chineseFeedbackClient;
import 'package:lelexue_english/feedback_entry.dart' show englishFeedbackClient;
import 'package:lelexue_math/feedback/math_feedback.dart' show MathFeedback;
import 'package:lelexue_physics/feedback_entry.dart' show physicsFeedbackClient;
import 'package:shared/feedback/feedback.dart';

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

/// 生产用反馈客户端：会话令牌取自当前登录状态；没登录时提交返回失败（界面提示重试）。
IdentityFeedbackClient buildFeedbackClient(
  AuthController auth,
  String identityBaseUrl, {
  http.Client? client,
  Uri? page,
}) {
  final c = client ?? http.Client();
  return IdentityFeedbackClient(
    baseUrl: feedbackBaseUri(identityBaseUrl, page: page),
    sessionToken: () => auth.session?.sessionToken,
    httpPost: (uri, headers, body) async {
      final r = await c
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 15));
      return (status: r.statusCode, body: r.body);
    },
  );
}

/// 启动时调用一次：五科的「报告问题」「评价」都走同一个客户端。
void installFeedbackClients(FeedbackClient client) {
  englishFeedbackClient = client;
  MathFeedback.client = client;
  chineseFeedbackClient = client;
  physicsFeedbackClient = client;
  chemistryFeedbackClient = client;
}
