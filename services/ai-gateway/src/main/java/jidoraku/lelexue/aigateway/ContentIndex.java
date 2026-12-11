package jidoraku.lelexue.aigateway;

import java.util.List;
import java.util.Map;

/** 按学科隔离的内容向量索引；检索永远只在给定学科内进行。 */
public interface ContentIndex {
    void add(String subject, String id, String text, Map<String, String> meta, List<Double> vector);

    /** 余弦相似度降序，meta 必须包含 filter 的全部键值。 */
    List<Chunk> search(String subject, List<Double> vector, Map<String, String> filter, int topK);
}
