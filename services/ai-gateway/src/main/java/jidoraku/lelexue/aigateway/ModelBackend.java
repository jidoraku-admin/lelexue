package jidoraku.lelexue.aigateway;

/** 后端适配器；型号等由配置决定，不进常量。后端不可用时抛 BackendUnavailableException。 */
public interface ModelBackend {
    String complete(GatewayRequest request) throws BackendUnavailableException;

    class BackendUnavailableException extends Exception {
        public BackendUnavailableException(String message) { super(message); }
    }
}
