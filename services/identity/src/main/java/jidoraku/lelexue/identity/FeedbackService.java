package jidoraku.lelexue.identity;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * 纠错评价入口的后端（S-72-a，决定 0092，docs/architecture/shared/feedback.md）。
 * 提交人身份由服务端按会话账号类型判定，请求体里没有身份字段；审核视图不含 account_id。
 */
@Service
public class FeedbackService {

    public static final String RATE_LIMITED = "rate_limited";
    public static final String EVIDENCE_MISSING = "evidence_missing";
    public static final String PII_SUSPECTED = "pii_suspected";
    public static final int DAILY_LIMIT = 10;
    public static final int PAGE_SIZE = 50;
    public static final int RESOLVED_RETENTION_DAYS = 90;
    public static final String UNSURE = "unsure";

    private static final Set<String> SUBJECTS = Set.of("english", "math", "chinese", "physics", "chemistry", "shared");
    private static final Set<String> TARGET_KINDS = Set.of("video", "game");
    private static final Set<String> KINDS = Set.of("correction", "rating");
    private static final Set<String> WRONG_KINDS = Set.of(
            "wrong_answer", "wrong_char_or_pinyin", "wrong_picture_sound", "unclear", "other");
    private static final Set<String> CATEGORIES = Set.of(
            "content_error", "picture_sound", "too_hard_easy", "not_fun", "bug", "other");
    private static final Set<String> RATINGS = Set.of("good", "ok", "bad");
    private static final Set<String> DECISIONS = Set.of("adopted", "rejected", "duplicate");
    private static final Set<String> ADMIN_STATUSES = Set.of("new", "adopted", "rejected", "duplicate", "done");
    private static final Pattern TOKEN = Pattern.compile("[A-Za-z0-9_.:\\-]{1,64}");
    private static final Pattern SHORT = Pattern.compile("[A-Za-z0-9_.:\\- ]{1,32}");
    /** 11 位手机号与 18 位证件号形态（先去掉数字间的空格与横线再查）。 */
    private static final Pattern PHONE = Pattern.compile("(?<!\\d)1\\d{10}(?!\\d)");
    private static final Pattern ID_NO = Pattern.compile("(?<!\\d)\\d{17}[\\dXx](?!\\d)");
    private static final Pattern DIGIT_GAP = Pattern.compile("(?<=\\d)[\\s\\-]+(?=\\d)");

    public record RecentOp(String type, String option) {}

    public record SubmitRequest(
            String targetKind, String subject, String unit, String lesson, String targetId, Integer positionSec,
            String kind, String wrongTarget, String wrongKind, String expected, String textbookPage,
            List<String> reasons, String rating, String sceneId, List<RecentOp> recentOps,
            String category, String text, String appVersion) {}

    /** 提交结果：duplicate=true 表示同账号同位置同类别已收到，没有新增。 */
    public record SubmitResult(long id, boolean duplicate) {}

    /** 审核视图：不含账号。 */
    public record AdminItem(
            long id, String createdAt, String submitterRole, String ageBand, String targetKind, String subject,
            String unit, String lesson, String targetId, Integer positionSec, String kind, String wrongTarget,
            String wrongKind, String expected, boolean expectedUnsure, String textbookPage, List<String> reasons,
            String rating, String sceneId, String recentOps, boolean evidenceComplete, String category, String text,
            String appVersion, String status, String adoptNote, String owner, String reviewedAt) {}

    public record AdminPage(List<AdminItem> items, int page, int pageSize, long total) {}

    private final DataSource dataSource;
    private final ObjectMapper json = new ObjectMapper();

    @Autowired
    public FeedbackService(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    static String roleOf(AccountKind kind) {
        return switch (kind) {
            case STUDENT -> "student";
            case PARENT -> "parent";
            case CLASS_OR_INSTITUTION -> "teacher";
            case OPERATOR -> throw new IdentityException(IdentityException.FORBIDDEN, "operator cannot submit feedback");
        };
    }

    private static String blankToNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }

    private static void requireIn(Set<String> allowed, String v, String field) {
        if (v == null || !allowed.contains(v)) {
            throw new IdentityException("invalid " + field);
        }
    }

    private static void requireToken(String v, String field, boolean required) {
        if (v == null) {
            if (required) {
                throw new IdentityException(field + " required");
            }
            return;
        }
        if (!TOKEN.matcher(v).matches()) {
            throw new IdentityException("invalid " + field);
        }
    }

    static boolean looksLikePii(String s) {
        if (s == null) {
            return false;
        }
        String squeezed = DIGIT_GAP.matcher(s).replaceAll("");
        return PHONE.matcher(squeezed).find() || ID_NO.matcher(squeezed).find();
    }

    public SubmitResult submit(String accountId, AccountKind accountKind, SubmitRequest r) {
        String role = roleOf(accountKind);
        if (r == null) {
            throw new IdentityException("body required");
        }
        requireIn(TARGET_KINDS, r.targetKind(), "targetKind");
        requireIn(SUBJECTS, r.subject(), "subject");
        requireIn(KINDS, r.kind(), "kind");
        requireToken(r.targetId(), "targetId", true);
        String unit = blankToNull(r.unit());
        String lesson = blankToNull(r.lesson());
        if ((unit != null && !SHORT.matcher(unit).matches()) || (lesson != null && !SHORT.matcher(lesson).matches())) {
            throw new IdentityException("invalid unit or lesson");
        }
        String wrongTarget = blankToNull(r.wrongTarget());
        requireToken(wrongTarget, "wrongTarget", false);
        String sceneId = blankToNull(r.sceneId());
        requireToken(sceneId, "sceneId", false);
        String appVersion = blankToNull(r.appVersion());
        if (appVersion != null && !SHORT.matcher(appVersion).matches()) {
            throw new IdentityException("invalid appVersion");
        }
        if (r.positionSec() != null && (r.positionSec() < 0 || r.positionSec() > 86_400)) {
            throw new IdentityException("invalid positionSec");
        }
        String text = blankToNull(r.text());
        if (text != null && text.codePointCount(0, text.length()) > 200) {
            throw new IdentityException("text too long");
        }
        String expected = blankToNull(r.expected());
        if (expected != null && expected.codePointCount(0, expected.length()) > 100) {
            throw new IdentityException("expected too long");
        }
        String page = blankToNull(r.textbookPage());
        if (page != null && (page.length() > 16 || !"teacher".equals(role))) {
            throw new IdentityException("invalid textbookPage");
        }
        if (looksLikePii(text) || looksLikePii(expected) || looksLikePii(page)) {
            throw new IdentityException(PII_SUSPECTED, "personal information is not accepted");
        }
        List<RecentOp> ops = r.recentOps() == null ? List.of() : r.recentOps();
        if (ops.size() > 5) {
            throw new IdentityException("recentOps at most 5");
        }
        for (RecentOp op : ops) {
            if (op == null) {
                throw new IdentityException("invalid recentOps");
            }
            requireToken(op.type(), "recentOps.type", true);
            requireToken(op.option(), "recentOps.option", false);
        }
        List<String> reasons = r.reasons() == null ? List.of() : r.reasons();
        if (reasons.size() > 6) {
            throw new IdentityException("reasons at most 6");
        }
        for (String reason : reasons) {
            requireToken(reason, "reasons", true);
        }
        boolean hasPosition = r.positionSec() != null || sceneId != null;
        String wrongKind = blankToNull(r.wrongKind());
        String rating = blankToNull(r.rating());
        boolean complete;
        String category;
        if ("correction".equals(r.kind())) {
            if (wrongKind != null) {
                requireIn(WRONG_KINDS, wrongKind, "wrongKind");
            }
            if (wrongTarget == null || expected == null) {
                throw new IdentityException(EVIDENCE_MISSING, "wrongTarget and expected required");
            }
            if (UNSURE.equals(expected) && "teacher".equals(role)) {
                throw new IdentityException(EVIDENCE_MISSING, "teacher must give the expected answer");
            }
            complete = wrongKind != null && hasPosition;
            category = r.category() == null ? "content_error" : r.category();
        } else {
            if (rating != null) {
                requireIn(RATINGS, rating, "rating");
            }
            if (rating == null || reasons.isEmpty() || !hasPosition) {
                throw new IdentityException(EVIDENCE_MISSING, "rating needs rating, reasons and position");
            }
            complete = true;
            category = r.category() == null ? "other" : r.category();
        }
        requireIn(CATEGORIES, category, "category");
        String reasonsText = reasons.isEmpty() ? null : String.join(",", reasons);
        String opsText;
        try {
            opsText = ops.isEmpty() ? null : json.writeValueAsString(ops);
        } catch (JsonProcessingException e) {
            throw new IdentityException("invalid recentOps");
        }

        try (Connection c = dataSource.getConnection()) {
            String ageBand = "student".equals(role) ? ageBandOf(c, accountId) : null;
            Long existing = findDuplicate(c, accountId, r, sceneId, category);
            if (existing != null) {
                return new SubmitResult(existing, true);
            }
            if (countToday(c, accountId) >= DAILY_LIMIT) {
                throw new IdentityException(RATE_LIMITED, "daily feedback limit reached");
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO identity_feedback (account_id, submitter_role, age_band, target_kind, subject, unit, lesson, "
                            + "target_id, position_sec, kind, wrong_target, wrong_kind, expected, textbook_page, reasons, rating, "
                            + "scene_id, recent_ops, evidence_complete, category, text, app_version) "
                            + "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                    java.sql.Statement.RETURN_GENERATED_KEYS)) {
                int i = 1;
                ps.setString(i++, accountId);
                ps.setString(i++, role);
                ps.setString(i++, ageBand);
                ps.setString(i++, r.targetKind());
                ps.setString(i++, r.subject());
                ps.setString(i++, unit);
                ps.setString(i++, lesson);
                ps.setString(i++, r.targetId());
                if (r.positionSec() == null) {
                    ps.setNull(i++, java.sql.Types.INTEGER);
                } else {
                    ps.setInt(i++, r.positionSec());
                }
                ps.setString(i++, r.kind());
                ps.setString(i++, wrongTarget);
                ps.setString(i++, wrongKind);
                ps.setString(i++, expected);
                ps.setString(i++, page);
                ps.setString(i++, reasonsText);
                ps.setString(i++, rating);
                ps.setString(i++, sceneId);
                ps.setString(i++, opsText);
                ps.setBoolean(i++, complete);
                ps.setString(i++, category);
                ps.setString(i++, text);
                ps.setString(i, appVersion);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    keys.next();
                    return new SubmitResult(keys.getLong(1), false);
                }
            }
        } catch (SQLException e) {
            throw new IdentityException("submit feedback failed: " + e.getMessage());
        }
    }

    private static String ageBandOf(Connection c, String studentId) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement("SELECT stage FROM identity_account WHERE user_id = ?")) {
            ps.setString(1, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return null;
                }
                String stage = rs.getString(1);
                if (stage == null) {
                    return null;
                }
                return "primary".equals(stage) ? "小学" : "初中";
            }
        }
    }

    /** 同账号、同目标、同位置（片内秒数与画面标识）、同类别视为同一条。 */
    private static Long findDuplicate(Connection c, String accountId, SubmitRequest r, String sceneId, String category)
            throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT id FROM identity_feedback WHERE account_id = ? AND target_kind = ? AND subject = ? AND target_id = ? "
                        + "AND category = ? AND kind = ? AND (position_sec <=> ?) AND (scene_id <=> ?) "
                        + "AND (unit <=> ?) AND (lesson <=> ?) ORDER BY id LIMIT 1")) {
            ps.setString(1, accountId);
            ps.setString(2, r.targetKind());
            ps.setString(3, r.subject());
            ps.setString(4, r.targetId());
            ps.setString(5, category);
            ps.setString(6, r.kind());
            if (r.positionSec() == null) {
                ps.setNull(7, java.sql.Types.INTEGER);
            } else {
                ps.setInt(7, r.positionSec());
            }
            ps.setString(8, sceneId);
            ps.setString(9, blankToNull(r.unit()));
            ps.setString(10, blankToNull(r.lesson()));
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getLong(1) : null;
            }
        }
    }

    private static long countToday(Connection c, String accountId) throws SQLException {
        Instant start = LocalDate.now(ZoneOffset.UTC).atStartOfDay().toInstant(ZoneOffset.UTC);
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT COUNT(*) FROM identity_feedback WHERE account_id = ? AND created_at >= ?")) {
            ps.setString(1, accountId);
            ps.setTimestamp(2, Timestamp.from(start));
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getLong(1);
            }
        }
    }

    private static void requireOperator(AccountKind kind) {
        if (kind != AccountKind.OPERATOR) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
    }

    private static final String ORDER =
            " ORDER BY (CASE WHEN submitter_role = 'teacher' AND category = 'content_error' THEN 0 ELSE 1 END), "
                    + "(CASE WHEN evidence_complete THEN 0 ELSE 1 END), created_at DESC, id DESC";

    /** 审核列表：老师内容错误 > 依据齐全 > 其他，同级按时间倒序。 */
    public AdminPage list(AccountKind kind, String status, String subject, String category, String submitterRole, int page) {
        requireOperator(kind);
        if (status != null) {
            requireIn(ADMIN_STATUSES, status, "status");
        }
        if (subject != null) {
            requireIn(SUBJECTS, subject, "subject");
        }
        if (category != null) {
            requireIn(CATEGORIES, category, "category");
        }
        if (submitterRole != null) {
            requireIn(Set.of("teacher", "student", "parent"), submitterRole, "submitter_role");
        }
        int p = Math.max(page, 1);
        List<String> where = new ArrayList<>();
        List<String> args = new ArrayList<>();
        addFilter(where, args, "status", status);
        addFilter(where, args, "subject", subject);
        addFilter(where, args, "category", category);
        addFilter(where, args, "submitter_role", submitterRole);
        String clause = where.isEmpty() ? "" : " WHERE " + String.join(" AND ", where);
        try (Connection c = dataSource.getConnection()) {
            purgeResolved(c);
            long total;
            try (PreparedStatement ps = c.prepareStatement("SELECT COUNT(*) FROM identity_feedback" + clause)) {
                bind(ps, args);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    total = rs.getLong(1);
                }
            }
            List<AdminItem> items = new ArrayList<>();
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT * FROM identity_feedback" + clause + ORDER + " LIMIT " + PAGE_SIZE
                            + " OFFSET " + (long) (p - 1) * PAGE_SIZE)) {
                bind(ps, args);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        items.add(toItem(rs));
                    }
                }
            }
            return new AdminPage(items, p, PAGE_SIZE, total);
        } catch (SQLException e) {
            throw new IdentityException("list feedback failed: " + e.getMessage());
        }
    }

    /** 供导出脚本：按状态（可逗号分隔，仅 adopted/done）取清单，按编号升序。 */
    public List<AdminItem> adopted(AccountKind kind, String statuses) {
        requireOperator(kind);
        List<String> wanted = new ArrayList<>();
        for (String s : (statuses == null || statuses.isBlank() ? "adopted" : statuses).split(",")) {
            String t = s.trim();
            if (!t.equals("adopted") && !t.equals("done")) {
                throw new IdentityException("invalid status");
            }
            wanted.add(t);
        }
        String marks = String.join(",", wanted.stream().map(w -> "?").toList());
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT * FROM identity_feedback WHERE status IN (" + marks + ") ORDER BY id")) {
            bind(ps, wanted);
            List<AdminItem> items = new ArrayList<>();
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    items.add(toItem(rs));
                }
            }
            return items;
        } catch (SQLException e) {
            throw new IdentityException("list adopted failed: " + e.getMessage());
        }
    }

    public void decide(AccountKind kind, String operatorId, long id, String decision, String note, String owner) {
        requireOperator(kind);
        requireIn(DECISIONS, decision, "decision");
        String n = blankToNull(note);
        String o = blankToNull(owner);
        if ("adopted".equals(decision)) {
            if (n == null || o == null) {
                throw new IdentityException("adopted needs note and owner");
            }
            requireIn(SUBJECTS, o, "owner");
        } else {
            o = null;
        }
        if (n != null && n.codePointCount(0, n.length()) > 200) {
            throw new IdentityException("note too long");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_feedback SET status = ?, adopt_note = ?, owner = ?, reviewed_by = ?, "
                             + "reviewed_at = CURRENT_TIMESTAMP(3) WHERE id = ? AND status <> 'done'")) {
            ps.setString(1, decision);
            ps.setString(2, n);
            ps.setString(3, o);
            ps.setString(4, operatorId);
            ps.setLong(5, id);
            if (ps.executeUpdate() == 0) {
                requireExists(c, id);
                throw new IdentityException("feedback already done");
            }
        } catch (SQLException e) {
            throw new IdentityException("decide feedback failed: " + e.getMessage());
        }
    }

    public void markDone(AccountKind kind, String operatorId, long id) {
        requireOperator(kind);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_feedback SET status = 'done', reviewed_by = ?, reviewed_at = CURRENT_TIMESTAMP(3) "
                             + "WHERE id = ? AND status = 'adopted'")) {
            ps.setString(1, operatorId);
            ps.setLong(2, id);
            if (ps.executeUpdate() == 0) {
                requireExists(c, id);
                throw new IdentityException("only adopted feedback can be marked done");
            }
        } catch (SQLException e) {
            throw new IdentityException("mark done failed: " + e.getMessage());
        }
    }

    private static void requireExists(Connection c, long id) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement("SELECT 1 FROM identity_feedback WHERE id = ?")) {
            ps.setLong(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "feedback not found");
                }
            }
        }
    }

    /** rejected/duplicate 满 90 天清理（feedback.md §1）。 */
    int purgeResolved() {
        try (Connection c = dataSource.getConnection()) {
            return purgeResolved(c);
        } catch (SQLException e) {
            throw new IdentityException("purge feedback failed: " + e.getMessage());
        }
    }

    private static int purgeResolved(Connection c) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "DELETE FROM identity_feedback WHERE status IN ('rejected','duplicate') AND reviewed_at < ?")) {
            ps.setTimestamp(1, Timestamp.from(Instant.now().minus(RESOLVED_RETENTION_DAYS, ChronoUnit.DAYS)));
            return ps.executeUpdate();
        }
    }

    private static void addFilter(List<String> where, List<String> args, String column, String value) {
        if (value != null && !value.isBlank()) {
            where.add(column + " = ?");
            args.add(value);
        }
    }

    private static void bind(PreparedStatement ps, List<String> args) throws SQLException {
        for (int i = 0; i < args.size(); i++) {
            ps.setString(i + 1, args.get(i));
        }
    }

    private static AdminItem toItem(ResultSet rs) throws SQLException {
        String reasons = rs.getString("reasons");
        String expected = rs.getString("expected");
        int pos = rs.getInt("position_sec");
        Integer position = rs.wasNull() ? null : pos;
        Timestamp reviewed = rs.getTimestamp("reviewed_at");
        return new AdminItem(
                rs.getLong("id"), rs.getTimestamp("created_at").toInstant().toString(),
                rs.getString("submitter_role"), rs.getString("age_band"), rs.getString("target_kind"),
                rs.getString("subject"), rs.getString("unit"), rs.getString("lesson"), rs.getString("target_id"),
                position, rs.getString("kind"), rs.getString("wrong_target"), rs.getString("wrong_kind"),
                UNSURE.equals(expected) ? null : expected, UNSURE.equals(expected), rs.getString("textbook_page"),
                reasons == null ? List.of() : List.of(reasons.split(",")), rs.getString("rating"),
                rs.getString("scene_id"), rs.getString("recent_ops"), rs.getBoolean("evidence_complete"),
                rs.getString("category"), rs.getString("text"), rs.getString("app_version"), rs.getString("status"),
                rs.getString("adopt_note"), rs.getString("owner"), reviewed == null ? null : reviewed.toInstant().toString());
    }
}
