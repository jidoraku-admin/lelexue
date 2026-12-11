package jidoraku.lelexue.aigateway;

import java.util.List;

/** 结果：rejectedFields 只列字段名，不含值。 */
public record GatewayResult(Status status, Route route, String text, List<String> rejectedFields) {
    public GatewayResult {
        rejectedFields = rejectedFields == null ? List.of() : List.copyOf(rejectedFields);
    }
}
