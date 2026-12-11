package jidoraku.lelexue.aigateway;

import java.util.List;

/** 向量化结果：rejectedFields 只列字段名，不含值。 */
public record EmbedResult(Status status, Route route, List<List<Double>> vectors, List<String> rejectedFields) {
    public EmbedResult {
        vectors = vectors == null ? List.of() : List.copyOf(vectors);
        rejectedFields = rejectedFields == null ? List.of() : List.copyOf(rejectedFields);
    }
}
