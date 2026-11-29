package jidoraku.lelexue.dataplatform;

import com.mysql.cj.jdbc.MysqlDataSource;
import java.sql.SQLException;
import java.time.Instant;
import java.util.List;
import java.util.Objects;

/**
 * 死信只读查看入口（#92 F7）。供数据平台负责人人工查看死信（保留 30 天，见 #1 裁定）。
 *
 * <p>只读：只调用 {@link OutboxStore#deadLetters()}（SELECT），不修改、不重放。重放另行立项。
 *
 * <p>命令行用法（密码只从环境变量读取，不接受命令行参数，避免进入 shell 历史）：
 * <pre>
 * DP_DB_PASSWORD=... java -cp target/classes:&lt;依赖&gt; jidoraku.lelexue.dataplatform.DeadLetterInspector \
 *     jdbc:mysql://host:3306/lelexue_dp dp_reader [limit]
 * </pre>
 * 输出包含 userId，请勿外发。
 */
public final class DeadLetterInspector {

    static final int DEFAULT_LIMIT = 50;
    static final int MAX_LIMIT = 1000;
    static final int MAX_ERROR_CHARS = 200;
    static final String PASSWORD_ENV = "DP_DB_PASSWORD";

    /** 死信的一行展示字段。 */
    public record DeadLetterEntry(
            String eventId,
            String userId,
            String subject,
            String knowledgePointId,
            int level,
            int attempts,
            Instant createdAt,
            Instant updatedAt,
            String lastError) {
    }

    private DeadLetterInspector() {
    }

    /**
     * 列出死信，按创建时间升序，最多 {@code limit} 条。
     *
     * @throws IllegalArgumentException limit 不在 1–1000 之间
     */
    public static List<DeadLetterEntry> list(OutboxStore store, int limit) {
        Objects.requireNonNull(store, "store");
        if (limit < 1 || limit > MAX_LIMIT) {
            throw new IllegalArgumentException("limit 须在 1–" + MAX_LIMIT + " 之间: " + limit);
        }
        return store.deadLetters().stream()
                .limit(limit)
                .map(DeadLetterInspector::toEntry)
                .toList();
    }

    /** 渲染为制表符分隔的文本，首行为表头。错误信息中的制表符与换行会被替换，并截断。 */
    public static String render(List<DeadLetterEntry> entries) {
        StringBuilder sb = new StringBuilder();
        sb.append("event_id\tuser_id\tsubject\tknowledge_point_id\tlevel\tattempts\tcreated_at\tupdated_at\tlast_error\n");
        for (DeadLetterEntry e : entries) {
            sb.append(String.join("\t",
                    e.eventId(),
                    e.userId(),
                    e.subject(),
                    e.knowledgePointId(),
                    Integer.toString(e.level()),
                    Integer.toString(e.attempts()),
                    String.valueOf(e.createdAt()),
                    String.valueOf(e.updatedAt()),
                    sanitize(e.lastError())))
                    .append('\n');
        }
        sb.append("共 ").append(entries.size()).append(" 条死信\n");
        return sb.toString();
    }

    static String sanitize(String error) {
        if (error == null) {
            return "";
        }
        String flat = error.replaceAll("[\\t\\r\\n]+", " ");
        return flat.length() <= MAX_ERROR_CHARS ? flat : flat.substring(0, MAX_ERROR_CHARS) + "…";
    }

    /** 命令行参数解析结果。 */
    record Options(String jdbcUrl, String user, int limit) {
    }

    /** 解析参数：jdbcUrl、user、可选 limit。 */
    static Options parseArgs(String[] args) {
        if (args.length < 2 || args.length > 3) {
            throw new IllegalArgumentException("用法: DeadLetterInspector <jdbcUrl> <user> [limit]（密码通过环境变量 "
                    + PASSWORD_ENV + " 提供）");
        }
        int limit = DEFAULT_LIMIT;
        if (args.length == 3) {
            try {
                limit = Integer.parseInt(args[2]);
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("limit 必须是整数: " + args[2]);
            }
        }
        if (limit < 1 || limit > MAX_LIMIT) {
            throw new IllegalArgumentException("limit 须在 1–" + MAX_LIMIT + " 之间: " + limit);
        }
        return new Options(args[0], args[1], limit);
    }

    public static void main(String[] args) {
        Options options;
        try {
            options = parseArgs(args);
        } catch (IllegalArgumentException e) {
            System.err.println(e.getMessage());
            System.exit(2);
            return;
        }
        String password = System.getenv(PASSWORD_ENV);
        if (password == null) {
            System.err.println("未设置环境变量 " + PASSWORD_ENV);
            System.exit(2);
            return;
        }
        MysqlDataSource ds = new MysqlDataSource();
        ds.setURL(options.jdbcUrl());
        ds.setUser(options.user());
        ds.setPassword(password);
        try {
            List<DeadLetterEntry> entries = list(new JdbcOutboxStore(ds), options.limit());
            System.out.print(render(entries));
        } catch (IllegalStateException e) {
            // 不输出驱动原始消息以外的细节；原因链保留在异常中
            System.err.println("读取死信失败: " + e.getMessage()
                    + (e.getCause() instanceof SQLException sql ? "（SQLState " + sql.getSQLState() + "）" : ""));
            System.exit(1);
        }
    }

    private static DeadLetterEntry toEntry(OutboxRecord r) {
        MasteryChangedEvent e = r.event();
        return new DeadLetterEntry(
                e.eventId(),
                e.userId(),
                e.subject(),
                e.knowledgePointId().value(),
                e.level(),
                r.attempts(),
                r.createdAt(),
                r.updatedAt(),
                r.lastError());
    }
}
