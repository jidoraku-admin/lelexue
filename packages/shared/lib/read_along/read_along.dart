/// 英语整句跟读：端上语音识别评分接口（S-70-a，依据决定 0091、要求页 R10）。
///
/// 硬约束：
/// - 识别只在设备上完成；录音不出设备、不上传、不保存。本接口的任何返回值
///   都不含音频与原始识别文本，只回「像几成」与鼓励档位（不扣分、不排名）。
/// - 浏览器云端识别（如 Web Speech API）会把音频发到云端，不得使用：
///   [ReadAlongEngine.runsOnDevice] 必须为 true，否则 [ReadAlongService] 视为无引擎。
///   Web 端只有本机运行的识别（如本机 WASM 模型）才能注册；没有则 Web 端
///   不启用评分，调用方保留原有听读对比（[ReadAlongAvailability.unsupported]）。
/// - 不接入模型服务，不走 AI 网关（0048 第 14 行）。
/// - 开始识别前须有监护人授权（[ReadAlongConsentSource]），文案见 [ReadAlongTexts]。
/// 上线前须法务复核录音与未成年人语音条款（0017、0048、0091 第 2 条）。
///
/// 本文件定义接口、纯评分函数与服务；平台引擎（Android、iOS 离线识别，
/// Web 本机模型）按本接口另行实现并注册。
library read_along;

/// 鼓励档位：没有「不及格」，最低档也是鼓励再试。
enum ReadAlongTier { great, good, keepTrying }

/// 能不能用：不能用时调用方保留原有跟读（听读对比）。
enum ReadAlongAvailability {
  available,

  /// 本平台没有本机识别（含 Web 无本机模型）。
  unsupported,

  /// 设备上的离线识别资源不可用，不得回退到云端。
  offlineUnavailable,

  /// 未取得监护人授权。
  notAuthorized,
}

/// 评分结果：不含音频、不含识别原文。
class ReadAlongResult {
  const ReadAlongResult({required this.matchTenths, required this.tier});

  /// 「像几成」，0～10。
  final int matchTenths;
  final ReadAlongTier tier;

  /// 由像几成得到鼓励档位。阈值只是展示分档，不影响学习进度、不扣分。
  factory ReadAlongResult.fromTenths(int tenths) {
    final t = tenths.clamp(0, 10);
    final tier = t >= 8
        ? ReadAlongTier.great
        : t >= 5
            ? ReadAlongTier.good
            : ReadAlongTier.keepTrying;
    return ReadAlongResult(matchTenths: t, tier: tier);
  }
}

/// 平台引擎要实现的接口。引擎只回识别文本给本服务，文本不出本服务。
abstract class ReadAlongEngine {
  /// 必须真实地在设备上识别；会把音频发到云端的实现必须返回 false。
  bool get runsOnDevice;

  /// 离线识别当前是否可用（含语言包已就绪）。
  Future<bool> isOfflineReady();

  /// 听一次并返回识别文本。音频只留在引擎内存里，结束即丢弃，不得落盘。
  Future<String> listenOnce({required Duration timeout});
}

/// 监护人授权来源（由 identity 的授权状态提供）。
abstract class ReadAlongConsentSource {
  Future<bool> hasGuardianConsent();
}

/// 授权与提示文案（上线前须法务复核）。
class ReadAlongTexts {
  const ReadAlongTexts._();

  static const String consentTitle = '开启跟读评分';
  static const String consentBody = '跟读时会用手机自己的语音识别听你读，判断读得像几成。'
      '声音只在这台设备上处理，不会上传，也不会保存。'
      '需要家长同意后才能使用，家长可以随时关闭。';
  /// 家长页的未成年人条款（上线前须法务复核）。
  static const String guardianTerms = '1. 跟读评分只在家长同意后开启，孩子自己不能开启。\n'
      '2. 声音只在这台设备上识别，不上传、不保存，我们不会拿到录音。\n'
      '3. 结果只显示「像几成」和鼓励的话，不扣分、不排名。\n'
      '4. 家长或孩子随时可以关闭；关闭后再开启需要家长重新同意。';
  static const String unsupportedHint = '这台设备暂时不能打分，先听一听、跟着读吧。';
  static const String offlineHint = '需要先下载离线语音包才能打分，先听一听、跟着读吧。';
  static const Map<ReadAlongTier, String> encouragement = {
    ReadAlongTier.great: '读得真棒！',
    ReadAlongTier.good: '不错哦，再读一遍会更好！',
    ReadAlongTier.keepTrying: '再试一次，你可以的！',
  };
}

/// 把文本规整为小写单词序列：去标点，保留字母数字，撇号并入单词。
List<String> normalizeWords(String s) {
  final cleaned = s
      .toLowerCase()
      .replaceAll("'", '')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return cleaned.split(' ').where((w) => w.isNotEmpty).toList();
}

/// 纯函数：目标句与识别文本的相似度，折成 0～10 成。
/// 按单词序列的编辑距离计算，顺序、漏读、多读都会影响结果。
int scoreTenths(String target, String recognized) {
  final a = normalizeWords(target);
  final b = normalizeWords(recognized);
  if (a.isEmpty || b.isEmpty) return 0;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var best = prev[j] + 1;
      if (cur[j - 1] + 1 < best) best = cur[j - 1] + 1;
      if (prev[j - 1] + cost < best) best = prev[j - 1] + cost;
      cur[j] = best;
    }
    prev = cur;
  }
  final longest = a.length > b.length ? a.length : b.length;
  final similarity = 1 - prev[b.length] / longest;
  return (similarity * 10).round().clamp(0, 10);
}

/// 服务：校验引擎在设备上、取得授权，再识别并评分。
class ReadAlongService {
  ReadAlongService({ReadAlongEngine? engine, required this.consent})
      : _engine = (engine != null && engine.runsOnDevice) ? engine : null;

  /// 传入云端引擎（runsOnDevice 为 false）时按「无引擎」处理，不会被调用。
  final ReadAlongEngine? _engine;
  final ReadAlongConsentSource consent;

  Future<ReadAlongAvailability> availability() async {
    final e = _engine;
    if (e == null) return ReadAlongAvailability.unsupported;
    if (!await consent.hasGuardianConsent()) {
      return ReadAlongAvailability.notAuthorized;
    }
    if (!await e.isOfflineReady()) {
      return ReadAlongAvailability.offlineUnavailable;
    }
    return ReadAlongAvailability.available;
  }

  /// 听一遍并评分。不能用时返回 null，由调用方保留听读对比；绝不回退到云端。
  Future<ReadAlongResult?> scoreSentence(
    String target, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (await availability() != ReadAlongAvailability.available) return null;
    final text = await _engine!.listenOnce(timeout: timeout);
    return ReadAlongResult.fromTenths(scoreTenths(target, text));
  }
}
