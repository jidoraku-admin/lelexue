package jidoraku.lelexue.dataplatform;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import javax.sql.DataSource;

/**
 * D-16 学情报告切片 2：离线分析（只读）。
 * 按学科汇总各知识点的群体数据：学习人数、作答数、答对数、已达到各星级的人数。
 * 只读 mastery_attempt 与 mastery_published，不写表；结果不含任何用户标识。
 * 学习人数少于 minLearners 的知识点整行不输出，避免从小群体统计反推个人（未成年人数据，最小成组口径）。
 */
public final class KnowledgePointCohortAnalysis {

    public static final int DEFAULT_MIN_LEARNERS = 5;

    /** 单个知识点的群体统计；levelCounts 下标 i 为「已达到 i+1 星的人数」，共 3 档。 */
    public record Row(String knowledgePointId, int learners, long attempts, long correct,
                      List<Integer> levelCounts) {
        /** 正确率，作答数为 0 时返回 0。 */
        public double accuracy() {
            return attempts == 0 ? 0.0 : (double) correct / attempts;
        }
    }

    private final DataSource dataSource;
    private final int minLearners;

    public KnowledgePointCohortAnalysis(DataSource dataSource) {
        this(dataSource, DEFAULT_MIN_LEARNERS);
    }

    public KnowledgePointCohortAnalysis(DataSource dataSource, int minLearners) {
        if (minLearners < 1) throw new IllegalArgumentException("minLearners 必须 >= 1");
        this.dataSource = dataSource;
        this.minLearners = minLearners;
    }

    /** 返回某学科下达到最小成组人数的知识点，按知识点编码排序。 */
    public List<Row> bySubject(String subject) {
        if (subject == null || subject.isEmpty()) throw new IllegalArgumentException("subject 不能为空");
        List<Row> out = new ArrayList<>();
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement("""
                     SELECT a.knowledge_point_id,
                            COUNT(DISTINCT a.user_id) AS learners,
                            COUNT(*) AS attempts,
                            COALESCE(SUM(a.correct), 0) AS correct,
                            (SELECT COUNT(*) FROM mastery_published p
                              WHERE p.subject = a.subject AND p.knowledge_point_id = a.knowledge_point_id
                                AND p.level = 1) AS l1,
                            (SELECT COUNT(*) FROM mastery_published p
                              WHERE p.subject = a.subject AND p.knowledge_point_id = a.knowledge_point_id
                                AND p.level = 2) AS l2,
                            (SELECT COUNT(*) FROM mastery_published p
                              WHERE p.subject = a.subject AND p.knowledge_point_id = a.knowledge_point_id
                                AND p.level = 3) AS l3
                     FROM mastery_attempt a
                     WHERE a.subject = ?
                     GROUP BY a.subject, a.knowledge_point_id
                     HAVING COUNT(DISTINCT a.user_id) >= ?
                     ORDER BY a.knowledge_point_id""")) {
            ps.setString(1, subject);
            ps.setInt(2, minLearners);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    out.add(new Row(rs.getString("knowledge_point_id"), rs.getInt("learners"),
                            rs.getLong("attempts"), rs.getLong("correct"),
                            List.of(rs.getInt("l1"), rs.getInt("l2"), rs.getInt("l3"))));
                }
            }
        } catch (SQLException ex) {
            throw new IllegalStateException("群体学情分析失败", ex);
        }
        return out;
    }
}
