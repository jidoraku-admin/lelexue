package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import javax.sql.DataSource;

/**
 * D-15 学情报告切片 1：知识点学情查询（只读）。
 * 只读取 mastery_attempt 与 mastery_published，不写入任何表；按 (userId, subject) 汇总各知识点的
 * 作答数、答对数与已达到的最高星级（0 表示尚未达到任何星级）。
 */
public final class KnowledgePointReportQuery {

    /** 单个知识点的学情行。 */
    public record Row(String knowledgePointId, int attempts, int correct, int highestLevel) {
    }

    private final DataSource dataSource;

    public KnowledgePointReportQuery(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    /** 返回该用户在某学科下有作答记录的知识点，按知识点编码排序。 */
    public List<Row> byUserAndSubject(String userId, String subject) {
        if (userId == null || userId.isEmpty()) throw new IllegalArgumentException("userId 不能为空");
        if (subject == null || subject.isEmpty()) throw new IllegalArgumentException("subject 不能为空");
        List<Row> out = new ArrayList<>();
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement("""
                     SELECT a.knowledge_point_id,
                            COUNT(*) AS attempts,
                            COALESCE(SUM(a.correct), 0) AS correct,
                            COALESCE((SELECT MAX(p.level) FROM mastery_published p
                                      WHERE p.user_id = a.user_id AND p.subject = a.subject
                                        AND p.knowledge_point_id = a.knowledge_point_id), 0) AS highest
                     FROM mastery_attempt a
                     WHERE a.user_id = ? AND a.subject = ?
                     GROUP BY a.user_id, a.subject, a.knowledge_point_id
                     ORDER BY a.knowledge_point_id""")) {
            ps.setString(1, userId);
            ps.setString(2, subject);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    out.add(new Row(rs.getString("knowledge_point_id"), rs.getInt("attempts"),
                            rs.getInt("correct"), rs.getInt("highest")));
                }
            }
        } catch (SQLException ex) {
            throw new IllegalStateException("学情查询失败", ex);
        }
        return out;
    }
}
