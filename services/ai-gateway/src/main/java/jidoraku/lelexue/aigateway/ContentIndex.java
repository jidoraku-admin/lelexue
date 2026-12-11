package jidoraku.lelexue.aigateway;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/** 学科内容向量索引（内存实现）：按学科隔离，只存教材/题库内容块，不存学生数据。 */
public final class ContentIndex {
    public record Chunk(String id, String text, double score) {}

    private record Entry(String id, String text, List<Double> vector) {}

    private final Map<String, List<Entry>> bySubject = new ConcurrentHashMap<>();

    /** 同学科同 id 覆盖。 */
    public void put(String subject, String id, String text, List<Double> vector) {
        List<Entry> list = bySubject.computeIfAbsent(subject, s -> new CopyOnWriteArrayList<>());
        list.removeIf(e -> e.id().equals(id));
        list.add(new Entry(id, text, List.copyOf(vector)));
    }

    public int size(String subject) {
        return bySubject.getOrDefault(subject, List.of()).size();
    }

    /** 只在给定学科内按余弦相似度取前 topK；维度不一致的条目跳过。 */
    public List<Chunk> search(String subject, List<Double> query, int topK) {
        List<Chunk> out = new ArrayList<>();
        for (Entry e : bySubject.getOrDefault(subject, List.of())) {
            if (e.vector().size() == query.size()) {
                out.add(new Chunk(e.id(), e.text(), cosine(query, e.vector())));
            }
        }
        out.sort(Comparator.comparingDouble(Chunk::score).reversed().thenComparing(Chunk::id));
        return List.copyOf(out.subList(0, Math.min(Math.max(topK, 0), out.size())));
    }

    static double cosine(List<Double> a, List<Double> b) {
        double dot = 0, na = 0, nb = 0;
        for (int i = 0; i < a.size(); i++) {
            dot += a.get(i) * b.get(i);
            na += a.get(i) * a.get(i);
            nb += b.get(i) * b.get(i);
        }
        return na == 0 || nb == 0 ? 0 : dot / (Math.sqrt(na) * Math.sqrt(nb));
    }
}
