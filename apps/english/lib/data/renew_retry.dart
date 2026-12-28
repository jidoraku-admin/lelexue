import 'package:http/http.dart' as http;

/// 401 后换令牌函数（S-81-k，hub 注入 AuthController.renewToken）：
/// 传入失败的令牌，返回别的标签页换发的新令牌；取不到返回 null。
typedef RenewToken = Future<String?> Function(String? failed);

/// 带令牌的 POST：收到 401 且有 [renewToken] 时，换一次令牌重发一次（EN-T-714）。
/// 新令牌为空或与失败令牌相同不重发；只重发一次，仍 401 原样交回，由调用方当登录失效。
Future<http.Response> postWithRenew({
  required http.Client client,
  required Uri uri,
  required String token,
  required String body,
  RenewToken? renewToken,
  Duration timeout = const Duration(seconds: 10),
}) async {
  Future<http.Response> send(String t) => client
      .post(
        uri,
        headers: {
          'content-type': 'application/json',
          'Authorization': 'Bearer $t',
        },
        body: body,
      )
      .timeout(timeout);
  var res = await send(token);
  if (res.statusCode == 401 && renewToken != null) {
    final fresh = await renewToken(token);
    if (fresh != null && fresh.isNotEmpty && fresh != token) {
      res = await send(fresh);
    }
  }
  return res;
}
