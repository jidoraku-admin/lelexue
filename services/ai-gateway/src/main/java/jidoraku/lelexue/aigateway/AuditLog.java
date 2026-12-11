package jidoraku.lelexue.aigateway;

import java.util.List;

/** 审计：只记元数据与命中的字段名，不记字段值与原始输入输出（第 5 节）。 */
public interface AuditLog {
    record Entry(String subject, Purpose purpose, Route route, Status status,
                 long elapsedMs, List<String> hitFieldNames) {
        public Entry {
            hitFieldNames = hitFieldNames == null ? List.of() : List.copyOf(hitFieldNames);
        }
    }

    void record(Entry entry);
}
