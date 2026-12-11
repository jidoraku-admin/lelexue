package jidoraku.lelexue.aigateway;

import java.util.List;
import java.util.Map;

/**
 * 网关请求。fieldNames 为结构化 payload 的字段名（含 variables 键名），只扫描名字；
 * texts 仅用于文本模式兜底扫描。userId 出现即视为学生相关。
 */
public record GatewayRequest(String subject, Purpose purpose, String userId,
                             List<String> fieldNames, List<String> texts,
                             Map<String, String> variables) {
    public GatewayRequest {
        fieldNames = fieldNames == null ? List.of() : List.copyOf(fieldNames);
        texts = texts == null ? List.of() : List.copyOf(texts);
        variables = variables == null ? Map.of() : Map.copyOf(variables);
    }
}
