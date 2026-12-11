package jidoraku.lelexue.aigateway;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/** 内存实现（第一期）；各学科各自一个列表，互不可见。 */
public final class InMemoryContentIndex implements ContentIndex {
    private record Entry(String id, String text, Map<String, String> meta, List<Double> vector) {}

    private final Map<String, List<Entry>> bySubject = new ConcurrentHashMap<>();

    @Override
    public void add(String subject, String id, String text, Map<String, String> meta, List<Double> vector) {
        bySubject.computeIfAbsent(subject, s -> new CopyOnWriteArrayList<>())
            .add(new Entry(id, text, meta == null ? Map.of() : Map.copyOf(meta), List.copyOf(vector)));
    }

    @Override
    public List<Chunk> search(String subject, List<Double> vector, Map<String, String> filter, int topK) {
        List<Entry> entries = bySubject.getOrDefault(subject, List.of());
        List<Chunk> out = new ArrayList<>();
        for (Entry e : entries) {
            if (!e.meta().entrySet().containsAll(filter.entrySet())) {
                continue;
            }
            out.add(new Chunk(e.id(), e.text(), e.meta(), cosine(vector, e.vector())));
        }
        out.sort(Comparator.comparingDouble(Chunk::score).reversed());
        int n = Math.max(0, Math.min(topK, out.size()));
        return new ArrayList<>(out.subList(0, n));
    }

    static double cosine(List<Double> a, List<Double> b) {
        if (a.size() != b.size() || a.isEmpty()) {
            return 0;
        }
        double dot = 0;
        double na = 0;
        double nb = 0;
        for (int i = 0; i < a.size(); i++) {
            dot += a.get(i) * b.get(i);
            na += a.get(i) * a.get(i);
            nb += b.get(i) * b.get(i);
        }
        return na == 0 || nb == 0 ? 0 : dot / (Math.sqrt(na) * Math.sqrt(nb));
    }
}
