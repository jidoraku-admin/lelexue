import 'package:shared/consent/collection_gate.dart';

/// S-74-d：hub 进程级的收集状态。撤回 personal-info 后进入离线模式并清空埋点队列，
/// 撤回 push 后不再投递通知。任何调用身份服务或数据平台写接口的地方，拿到错误码后
/// 交给 [handleServerError]；各科埋点经 [telemetry] 入队，离线模式下自动丢弃。
/// 保留期与删除策略【待律师定】，这里只清队列，不删其他数据。
class HubCollection {
  HubCollection() {
    telemetry = TelemetryQueue(gate);
  }

  /// 进程级默认实例。
  static final HubCollection instance = HubCollection();

  final CollectionGate gate = CollectionGate();
  late final TelemetryQueue telemetry;

  bool get offlineMode => gate.offlineMode;

  /// 服务端写接口返回 consent_withdrawn 时按 [purpose] 撤回；返回是否已处理。
  bool handleServerError(String? code, ConsentPurpose purpose) =>
      gate.handleServerError(code, purpose);

  /// 换人登录或退出时恢复为默认（新账号按自己的同意状态重新判断）。
  void resetForNewSession() {
    gate.regrant(ConsentPurpose.personalInfo);
    gate.regrant(ConsentPurpose.push);
  }
}

/// 离线模式提示文字（给家长看的明确说明）。
const offlineModeNotice = '已撤回同意：孩子仍可离线学习，进度只保存在本机，不会上传。';
