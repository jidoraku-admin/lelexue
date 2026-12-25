/// 撤回同意后客户端停止收集与上传（S-74-d）。
///
/// 依据 docs/school-trial/account-data-lifecycle-rows.md 第 D 行：撤回 `personal-info`
/// 后客户端回到不收集的离线模式并清空埋点队列；撤回 `push` 后不再投递通知。
/// 服务端对应错误码为 `consent_withdrawn`（identity consent-check，PR #6789）。
/// 本文件只含纯逻辑，不含网络与存储；保留期与删除策略【待律师定】，此处只清队列，不删其他数据。
library collection_gate;

/// 同意事项，与服务端 purpose 取值一致。
enum ConsentPurpose { personalInfo, push }

extension ConsentPurposeWire on ConsentPurpose {
  String get wire => this == ConsentPurpose.personalInfo ? 'personal-info' : 'push';
}

/// 服务端撤回错误码。
const String consentWithdrawnCode = 'consent_withdrawn';

/// 收集闸门：记录各事项是否已被撤回。
class CollectionGate {
  final Set<ConsentPurpose> _withdrawn = {};
  final List<void Function(ConsentPurpose)> _listeners = [];

  /// 是否处于不收集的离线模式（personal-info 已撤回）。
  bool get offlineMode => _withdrawn.contains(ConsentPurpose.personalInfo);

  bool get canCollect => !offlineMode;
  bool get canPush => !_withdrawn.contains(ConsentPurpose.push);

  /// 撤回发生时的回调（用于清队列等）。
  void addWithdrawListener(void Function(ConsentPurpose) listener) => _listeners.add(listener);

  /// 记录撤回。重复撤回不重复触发回调。
  void withdraw(ConsentPurpose purpose) {
    if (!_withdrawn.add(purpose)) return;
    for (final l in List.of(_listeners)) {
      l(purpose);
    }
  }

  /// 重新同意后恢复（监护人再次授权）。不恢复已清空的队列。
  void regrant(ConsentPurpose purpose) => _withdrawn.remove(purpose);

  /// 服务端返回的错误码若是 consent_withdrawn，按 [purpose] 撤回并返回 true。
  bool handleServerError(String? code, ConsentPurpose purpose) {
    if (code != consentWithdrawnCode) return false;
    withdraw(purpose);
    return true;
  }
}

/// 埋点上传队列（内存）。撤回 personal-info 后清空并拒收。
class TelemetryQueue {
  TelemetryQueue(this._gate) {
    _gate.addWithdrawListener((p) {
      if (p == ConsentPurpose.personalInfo) _items.clear();
    });
  }

  final CollectionGate _gate;
  final List<Map<String, Object?>> _items = [];

  int get length => _items.length;

  /// 入队；离线模式下丢弃并返回 false。
  bool enqueue(Map<String, Object?> event) {
    if (!_gate.canCollect) return false;
    _items.add(event);
    return true;
  }

  /// 取出待上传批次；离线模式下返回空，不上传。
  List<Map<String, Object?>> drain() {
    if (!_gate.canCollect) return const [];
    final out = List<Map<String, Object?>>.of(_items);
    _items.clear();
    return out;
  }
}
