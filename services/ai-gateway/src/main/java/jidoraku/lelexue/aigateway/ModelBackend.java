package jidoraku.lelexue.aigateway;

import java.util.List;

/** 后端适配器；型号等由配置决定，不进常量。后端不可用时抛 BackendUnavailableException。 */
public interface ModelBackend {
    String complete(GatewayRequest request) throws BackendUnavailableException;

    /** 向量化 request.texts()；默认不支持。 */
    default List<List<Double>> embed(GatewayRequest request) throws BackendUnavailableException {
        throw new BackendUnavailableException("embed unsupported");
    }

    class BackendUnavailableException extends Exception {
        public BackendUnavailableException(String message) { super(message); }
    }
}
