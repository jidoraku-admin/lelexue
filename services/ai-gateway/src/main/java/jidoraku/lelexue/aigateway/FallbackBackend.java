package jidoraku.lelexue.aigateway;

import java.util.List;
import java.util.function.Consumer;

/**
 * 主备后端：文本生成在主后端不可用（额度用完、超时、断线等）时改用备用后端。
 * 向量化不切换：两家的向量混进同一索引会让检索结果失真，主后端不可用时由网关返回 DEGRADED。
 * 只用于不含学生数据的 cloud 通道，网关已先做学生数据判定。
 */
public final class FallbackBackend implements ModelBackend {
    private final ModelBackend primary;
    private final ModelBackend backup;
    private final Consumer<String> onFallback;

    /** onFallback 收到主后端的失败原因（后端异常消息，不含密钥与请求内容）。 */
    public FallbackBackend(ModelBackend primary, ModelBackend backup, Consumer<String> onFallback) {
        this.primary = primary;
        this.backup = backup;
        this.onFallback = onFallback;
    }

    @Override
    public String complete(GatewayRequest request) throws BackendUnavailableException {
        try {
            return primary.complete(request);
        } catch (BackendUnavailableException e) {
            if (Thread.currentThread().isInterrupted()) {
                throw e;
            }
            onFallback.accept(e.getMessage());
            return backup.complete(request);
        }
    }

    @Override
    public List<List<Double>> embed(GatewayRequest request) throws BackendUnavailableException {
        return primary.embed(request);
    }
}
