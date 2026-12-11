package jidoraku.lelexue.aigateway;

import java.util.Map;

/** 内容索引片段：只含教材/题库内容与元数据，不含学生数据。 */
public record Chunk(String id, String text, Map<String, String> meta, double score) {
    public Chunk {
        meta = meta == null ? Map.of() : Map.copyOf(meta);
    }
}
