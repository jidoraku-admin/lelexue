package jidoraku.lelexue.aigateway;

import java.util.List;

/** 检索结果：rejectedFields 只列字段名，不含值。 */
public record RetrieveResult(Status status, Route route, List<ContentIndex.Chunk> chunks, List<String> rejectedFields) {
    public RetrieveResult {
        chunks = chunks == null ? List.of() : List.copyOf(chunks);
        rejectedFields = rejectedFields == null ? List.of() : List.copyOf(rejectedFields);
    }
}
