package jidoraku.lelexue.identity;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import javax.sql.DataSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * 纠错评价（S-72-a，决定 0092，docs/architecture/shared/feedback.md）。
 * 提交人身份由服务端按会话账号类型判定；审核接口返回项不含 account_id。
 */
@Service
public class FeedbackService {

    public static final String EVIDENCE_MISSING = "evidence_missing";
    public static final String PII_SUSPECTED = "pii_suspected";
    public static final String DAILY_LIMIT = "daily_limit";
    public static final String UNSURE = "unsure";
    static final int DAILY_MAX = 10;
    static final int PAGE_SIZE = 50;

    private static final Set<String> TARGET_KINDS = Set.of("video", "game");
    private static final Set<String> SUBJECTS = Set.of("english", "math", "chinese", "physics", "chemistry", "shared");
    private static final Set<String> KINDS = Set.of("correction", "rating");
    private static final Set<String> WRONG_KINDS =
            Set.of("wrong_answer", "wrong_char_or_pinyin", "wrong_picture_sound", "unclear", "other");
    private static final Set<String> CATEGORIES =
            Set.of("content_error", "picture_sound", "too_hard_easy", "not_fun", "bug", "other");
    private static final Set<String> RATINGS = Set.of("good", "ok", "bad");
    private static final Set<String> STATUSES = Set.of("new", "adopted", "rejected", "duplicate", "done");
    private static final Set<String> DECISIONS = Set.of("adopted", "rejected", "duplicate");
    private static final Set<String> ROLES = Set.of("teacher", "student", "parent");
    private static final Pattern TOKEN = Pattern.compile("[A-Za-z0-9_.:-]{1,32}");
    /** 11 位手机号、18 位证件号形态（前后不紧邻其他数字）。 */
    private static final Pattern PHONE = Pattern.compile("(?<!\\d)1\\d{10}(?!\\d)");
    private static final Pattern ID_CARD = Pattern.compile("(?<!\\d)\\d{17}[0-9Xx](?!\\d)");

    /** 提交内容（字段名同 feedback.md 第 1 节，JSON 用 snake_case）。提交人身份不在其中，由会话决定。 */
    public record Submission(
            @JsonProperty("target_kind") String targetKind,
            String subject, String unit, String lesson,
            @JsonProperty("target_id") String targetId,
            @JsonProperty("position_sec") Integer positionSec,
            String kind,
            @JsonProperty("wrong_target") String wrongTarget,
            @JsonProperty("wrong_kind") String wrongKind,
            String expected,
            @JsonProperty("textbook_page") String textbookPage,
            List<String> reasons, String rating,
            @JsonProperty("scene_id") String sceneId,
            @JsonProperty("recent_ops") List<String> recentOps,
            String category, String text,
            @JsonProperty("app_version") String appVersion) {}

    public record Receipt(long id, boolean duplicate) {}

    private final DataSource dataSource;
    private final IdentityService identity;
    private final ObjectMapper json = new ObjectMapper();

    @Autowired
    public FeedbackService(DataSource dataSource, IdentityService identity) {
        this.dataSource = dataSource;
        this.identity = identity;
    }

    /** 账号类型 → 提交人身份。运营会话不得提交。 */
    static String roleOf(AccountKind kind) {
        return switch (kind) {
            case CLASS_OR_INSTITUTION -> "teacher";
            case STUDENT -> "student";
            case PARENT -> "parent";
            case OPERATOR -> throw new IdentityException(IdentityException.FORBIDDEN, "operator cannot submit feedback");
        };
    }

    public Receipt submit(String accountId, AccountKind kind, Submission s) {
        String role = roleOf(kind);
        if (s == null) {
            throw new IdentityException("body required");
        }
        requireIn(s.targetKind(), TARGET_KINDS, "target_kind");
        requireIn(s.subject(), SUBJECTS, "subject");
        requireIn(s.kind(), KINDS, "kind");
        requireIn(s.category(), CATEGORIES, "category");
        limit(s.unit(), 64, "unit");
        limit(s.lesson(), 64, "lesson");
        limit(s.targetId(), 64, "target_id");
        limit(s.sceneId(), 64, "scene_id");
        limit(s.wrongTarget(), 64, "wrong_target");
        limit(s.textbookPage(), 32, "textbook_page");
        limit(s.appVersion(), 32, "app_version");
        limit(s.text(), 200, "text");
        limit(s.expected(), 100, "expected");
        if (s.positionSec() != null && (s.positionSec() < 0 || s.positionSec() > 86400)) {
            throw new IdentityException("position_sec out of range");
        }
        if (s.wrongKind() != null && !WRONG_KINDS.contains(s.wrongKind())) {
            throw new IdentityException("wrong_kind invalid");
        }
        List<String> reasons = tokens(s.reasons(), 8, "reasons");
        List<String> ops = tokens(s.recentOps(), 5, "recent_ops");
        // 先拒个人信息，再看依据
        for (String free : new String[] {s.text(), s.expected(), s.textbookPage(), s.wrongTarget()}) {
            if (looksLikePii(free)) {
                throw new IdentityException(PII_SUSPECTED, "text looks like a phone or id number");
            }
        }
        boolean hasPosition = s.positionSec() != null || notBlank(s.sceneId());
        boolean complete;
        if ("correction".equals(s.kind())) {
            boolean unsure = UNSURE.equals(s.expected());
            if (!notBlank(s.wrongTarget()) || !notBlank(s.expected()) || (unsure && "teacher".equals(role))) {
                throw new IdentityException(EVIDENCE_MISSING, "wrong_target and expected required");
            }
            complete = notBlank(s.wrongKind()) && hasPosition;
        } else {
            if (reasons.isEmpty() || !hasPosition) {
                throw new IdentityException(EVIDENCE_MISSING, "reasons and position required");
            }
            requireIn(s.rating(), RATINGS, "rating");
            complete = true;
        }
        String ageBand = null;
        if (kind == AccountKind.STUDENT) {
            try {
                ageBand = identity.getStage(accountId);
            } catch (IdentityException e) {
                ageBand = null;
            }
        }
        String key = dedupKey(s);
        try (Connection c = dataSource.getConnection()) {
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT id FROM identity_feedback WHERE account_id = ? AND dedup_key = ? ORDER BY id LIMIT 1")) {
                ps.setString(1, accountId);
                ps.setString(2, key);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        return new Receipt(rs.getLong(1), true);
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "SELECT COUNT(*) FROM identity_feedback WHERE account_id = ? AND created_at >= ?")) {
                ps.setString(1, accountId);
                ps.setTimestamp(2, Timestamp.valueOf(LocalDate.now().atStartOfDay()));
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    if (rs.getInt(1) >= DAILY_MAX) {
                        throw new IdentityException(DAILY_LIMIT, "at most " + DAILY_MAX + " feedbacks per day");
                    }
                }
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "INSERT INTO identity_feedback (account_id, dedup_key, submitter_role, age_band, target_kind, subject, "
                            + "unit, lesson, target_id, position_sec, kind, wrong_target, wrong_kind, expected, textbook_page, "
                            + "reasons, rating, scene_id, recent_ops, evidence_complete, category, text, app_version) "
                            + "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                    Statement.RETURN_GENERATED_KEYS)) {
                int i = 1;
                ps.setString(i++, accountId);
                ps.setString(i++, key);
                ps.setString(i++, role);
                ps.setString(i++, ageBand);
                ps.setString(i++, s.targetKind());
                ps.setString(i++, s.subject());
                ps.setString(i++, s.unit());
                ps.setString(i++, s.lesson());
                ps.setString(i++, s.targetId());
                ps.setObject(i++, s.positionSec(), java.sql.Types.INTEGER);
                ps.setString(i++, s.kind());
                ps.setString(i++, s.wrongTarget());
                ps.setString(i++, s.wrongKind());
                ps.setString(i++, s.expected());
                ps.setString(i++, s.textbookPage());
                ps.setString(i++, reasons.isEmpty() ? null : toJson(reasons));
                ps.setString(i++, "rating".equals(s.kind()) ? s.rating() : null);
                ps.setString(i++, s.sceneId());
                ps.setString(i++, ops.isEmpty() ? null : toJson(ops));
                ps.setBoolean(i++, complete);
                ps.setString(i++, s.category());
                ps.setString(i++, s.text());
                ps.setString(i, s.appVersion());
                ps.executeUpdate();
                try (ResultSet rs = ps.getGeneratedKeys()) {
                    rs.next();
                    return new Receipt(rs.getLong(1), false);
                }
            }
        } catch (SQLException e) {
            throw new IdentityException("submit feedback failed: " + e.getMessage());
        }
    }

    /** 审核列表：不含 account_id。排序：老师内容错误 > 依据齐全 > 其他，同级按时间倒序。 */
    public Map<String, Object> list(AccountKind kind, String status, String subject, String category,
                                    String submitterRole, int page) {
        requireOperator(kind);
        if (status != null) requireIn(status, STATUSES, "status");
        if (subject != null) requireIn(subject, SUBJECTS, "subject");
        if (category != null) requireIn(category, CATEGORIES, "category");
        if (submitterRole != null) requireIn(submitterRole, ROLES, "submitter_role");
        if (page < 1) throw new IdentityException("page must be >= 1");
        StringBuilder where = new StringBuilder(" WHERE 1=1");
        List<String> args = new ArrayList<>();
        addFilter(where, args, "status", status);
        addFilter(where, args, "subject", subject);
        addFilter(where, args, "category", category);
        addFilter(where, args, "submitter_role", submitterRole);
        String order = " ORDER BY CASE WHEN submitter_role = 'teacher' AND category = 'content_error' THEN 0 "
                + "WHEN evidence_complete THEN 1 ELSE 2 END, created_at DESC, id DESC";
        return query(where.toString(), args, order, (page - 1) * PAGE_SIZE, PAGE_SIZE, page);
    }

    /** 已采用清单（导出脚本用）：status 只许 adopted 或 done，默认 adopted。 */
    public Map<String, Object> adopted(AccountKind kind, String status) {
        requireOperator(kind);
        String st = status == null ? "adopted" : status;
        if (!st.equals("adopted") && !st.equals("done")) {
            throw new IdentityException("status must be adopted or done");
        }
        return query(" WHERE status = ?", List.of(st), " ORDER BY id", 0, 100000, 1);
    }

    public void decide(String operatorId, AccountKind kind, long id, String decision, String note, String owner) {
        requireOperator(kind);
        requireIn(decision, DECISIONS, "decision");
        limit(note, 500, "note");
        if (looksLikePii(note)) {
            throw new IdentityException(PII_SUSPECTED, "note looks like a phone or id number");
        }
        String ownerValue = owner;
        if ("adopted".equals(decision)) {
            if (!notBlank(note) || !notBlank(owner)) {
                throw new IdentityException("note and owner required when adopted");
            }
            requireIn(owner, SUBJECTS, "owner");
        } else {
            ownerValue = null;
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_feedback SET status = ?, adopt_note = ?, owner = ?, reviewed_by = ?, "
                             + "reviewed_at = CURRENT_TIMESTAMP(3) WHERE id = ? AND status <> 'done'")) {
            ps.setString(1, decision);
            ps.setString(2, note);
            ps.setString(3, ownerValue);
            ps.setString(4, operatorId);
            ps.setLong(5, id);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "feedback not found or already done");
            }
        } catch (SQLException e) {
            throw new IdentityException("decide feedback failed: " + e.getMessage());
        }
    }

    public void done(String operatorId, AccountKind kind, long id) {
        requireOperator(kind);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_feedback SET status = 'done', reviewed_by = ?, reviewed_at = CURRENT_TIMESTAMP(3) "
                             + "WHERE id = ? AND status = 'adopted'")) {
            ps.setString(1, operatorId);
            ps.setLong(2, id);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "no adopted feedback with this id");
            }
        } catch (SQLException e) {
            throw new IdentityException("mark done failed: " + e.getMessage());
        }
    }

    // ---- 内部 ----

    private Map<String, Object> query(String where, List<String> args, String order, int offset, int size, int page) {
        String sql = "SELECT id, created_at, submitter_role, age_band, target_kind, subject, unit, lesson, target_id, "
                + "position_sec, kind, wrong_target, wrong_kind, expected, textbook_page, reasons, rating, scene_id, "
                + "recent_ops, evidence_complete, category, text, app_version, status, adopt_note, owner "
                + "FROM identity_feedback" + where + order + " LIMIT ? OFFSET ?";
        List<Map<String, Object>> items = new ArrayList<>();
        try (Connection c = dataSource.getConnection(); PreparedStatement ps = c.prepareStatement(sql)) {
            int i = 1;
            for (String a : args) ps.setString(i++, a);
            ps.setInt(i++, size);
            ps.setInt(i, offset);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("id", rs.getLong("id"));
                    m.put("created_at", String.valueOf(rs.getTimestamp("created_at").toInstant()));
                    for (String col : new String[] {"submitter_role", "age_band", "target_kind", "subject", "unit",
                            "lesson", "target_id"}) {
                        m.put(col, rs.getString(col));
                    }
                    int sec = rs.getInt("position_sec");
                    m.put("position_sec", rs.wasNull() ? null : sec);
                    for (String col : new String[] {"kind", "wrong_target", "wrong_kind", "expected", "textbook_page"}) {
                        m.put(col, rs.getString(col));
                    }
                    m.put("reasons", fromJson(rs.getString("reasons")));
                    m.put("rating", rs.getString("rating"));
                    m.put("scene_id", rs.getString("scene_id"));
                    m.put("recent_ops", fromJson(rs.getString("recent_ops")));
                    m.put("evidence_complete", rs.getBoolean("evidence_complete"));
                    for (String col : new String[] {"category", "text", "app_version", "status", "adopt_note", "owner"}) {
                        m.put(col, rs.getString(col));
                    }
                    m.put("unsure", UNSURE.equals(rs.getString("expected")));
                    items.add(m);
                }
            }
        } catch (SQLException e) {
            throw new IdentityException("list feedback failed: " + e.getMessage());
        }
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("items", items);
        out.put("page", page);
        return out;
    }

    private static void addFilter(StringBuilder where, List<String> args, String col, String value) {
        if (value != null) {
            where.append(" AND ").append(col).append(" = ?");
            args.add(value);
        }
    }

    private static boolean looksLikePii(String s) {
        return s != null && (PHONE.matcher(s).find() || ID_CARD.matcher(s).find());
    }

    private static void requireOperator(AccountKind kind) {
        if (kind != AccountKind.OPERATOR) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
    }

    private static void requireIn(String value, Set<String> allowed, String name) {
        if (value == null || !allowed.contains(value)) {
            throw new IdentityException(name + " invalid");
        }
    }

    private static void limit(String value, int max, String name) {
        if (value != null && value.length() > max) {
            throw new IdentityException(name + " too long");
        }
    }

    private static boolean notBlank(String s) {
        return s != null && !s.isBlank();
    }

    private static List<String> tokens(List<String> in, int max, String name) {
        if (in == null) return List.of();
        if (in.size() > max) {
            throw new IdentityException(name + " too many");
        }
        for (String t : in) {
            if (t == null || !TOKEN.matcher(t).matches()) {
                throw new IdentityException(name + " invalid");
            }
        }
        return in;
    }

    private static String dedupKey(Submission s) {
        String raw = String.join("\u001f", nz(s.targetKind()), nz(s.subject()), nz(s.unit()), nz(s.lesson()),
                nz(s.targetId()), String.valueOf(s.positionSec()), nz(s.sceneId()), nz(s.kind()), nz(s.category()));
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(raw.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    private static String nz(String s) {
        return s == null ? "" : s;
    }

    private String toJson(Object o) {
        try {
            return json.writeValueAsString(o);
        } catch (JsonProcessingException e) {
            throw new IdentityException("json failed");
        }
    }

    private List<String> fromJson(String s) {
        if (s == null) return List.of();
        try {
            return json.readValue(s, json.getTypeFactory().constructCollectionType(List.class, String.class));
        } catch (JsonProcessingException e) {
            return List.of();
        }
    }
}
