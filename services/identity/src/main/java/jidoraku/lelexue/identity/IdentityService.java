package jidoraku.lelexue.identity;

import javax.sql.DataSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Locale;

/**
 * 共享身份服务（持久化草稿，#23 P2）。
 *
 * 规则与 docs/architecture/shared/identity.md 一致：
 * - 家长账号默认最多 maxStudentsPerParent 名学生；班级或机构按 seat_limit 计价。
 * - 学生登录名 4–16 位小写字母或数字，全局唯一。
 * - 学生不能独立注册、付费；权益挂母账号，学生继承。
 * 席位计数在父账号行上加 FOR UPDATE 锁，保证并发创建学生时不超额。
 */
@Service
public final class IdentityService {

    /** 登录成功的结果。会话令牌由会话服务提供（S-31），本类不签发。 */
    public record LoginResult(String userId, AccountKind kind) {}

    private final DataSource dataSource;
    private final int maxStudentsPerParent;
    private final PasswordHasher hasher;
    private final LoginLockout lockout;
    /** 账号不存在时也做一次口令校验，使响应时间与账号存在时接近，避免枚举。 */
    private final String dummyHash;

    @Autowired
    public IdentityService(DataSource dataSource,
                           @Value("${identity.max-students-per-parent:3}") int maxStudentsPerParent) {
        this(dataSource, maxStudentsPerParent, new PasswordHasher(), new LoginLockout());
    }

    IdentityService(DataSource dataSource, int maxStudentsPerParent,
                    PasswordHasher hasher, LoginLockout lockout) {
        this.dataSource = dataSource;
        this.maxStudentsPerParent = maxStudentsPerParent;
        this.hasher = hasher;
        this.lockout = lockout;
        this.dummyHash = hasher.hash("dummy-password-for-timing");
    }

    /**
     * 为家长账号设置登录名与口令（identity.md §9.1、§9.2）。
     * 只能设置一次：账号已有登录名时拒绝。登录名全局唯一。
     */
    public void setParentCredential(String parentId, String loginName, String password) {
        if (!CredentialRules.isParentLoginName(loginName)) {
            throw new IdentityException("parent login name must be 6-20 lowercase letters or digits, with at least one letter");
        }
        if (!CredentialRules.isValidPassword(password, loginName)) {
            throw new IdentityException("password must be 8-32 characters and differ from the login name");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_account SET login_name = ?, password_hash = ? "
                             + "WHERE user_id = ? AND kind = 'PARENT' AND password_hash IS NULL")) {
            ps.setString(1, loginName.toLowerCase(Locale.ROOT));
            ps.setString(2, hasher.hash(password));
            ps.setString(3, parentId);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "parent account not found or already has a credential");
            }
        } catch (SQLException e) {
            if ("23000".equals(e.getSQLState())) {
                throw new IdentityException(IdentityException.LOGIN_NAME_TAKEN, "login name already in use");
            }
            throw new IdentityException("set credential failed: " + e.getMessage());
        }
    }

    /**
     * 账号加口令登录。账号不存在、口令错误一律抛出 invalid_credentials；
     * 连续失败达到上限后抛出 locked，锁定期间即使口令正确也拒绝。
     * 失败计数对所有登录名生效，包括不存在的登录名（identity.md §9.4）。
     */
    public LoginResult login(String loginName, String password) {
        return login(loginName, password, null, null);
    }

    /**
     * 同上，并按 identity.md §9.7 校验调用方意图 type（parent 或 student，null 表示不校验）并写审计。
     * type 与账号类型不符按 invalid_credentials 处理；type 取值非法为 bad_request。
     */
    public LoginResult login(String loginName, String password, String type, String sourceIp) {
        if (type != null && !"parent".equals(type) && !"student".equals(type)) {
            throw new IdentityException("type must be parent or student");
        }
        String key = normalise(loginName);
        if (lockout.isLocked(key)) {
            throw new CredentialException(CredentialException.LOCKED);
        }
        StoredCredential stored = findCredential(key);
        if (stored == null) {
            hasher.verify(password == null ? "" : password, dummyHash);
            return fail(key, null, sourceIp);
        }
        boolean passwordOk = hasher.verify(password, stored.passwordHash());
        boolean typeOk = type == null || stored.kind().name().equalsIgnoreCase(type);
        if (!passwordOk || !typeOk) {
            return fail(key, stored.userId(), sourceIp);
        }
        lockout.recordSuccess(key);
        writeAudit(stored.userId(), true, sourceIp);
        return new LoginResult(stored.userId(), stored.kind());
    }

    private LoginResult fail(String key, String userId, String sourceIp) {
        lockout.recordFailure(key);
        writeAudit(userId, false, sourceIp);
        throw new CredentialException(CredentialException.INVALID_CREDENTIALS);
    }

    private void writeAudit(String userId, boolean success, String sourceIp) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_login_audit (user_id, success, source_ip) VALUES (?, ?, ?)")) {
            ps.setString(1, userId);
            ps.setBoolean(2, success);
            ps.setString(3, sourceIp);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("login audit failed");
        }
    }

    /**
     * 修改口令。必须提供旧口令；旧口令错误计入失败锁定，防止借改口令接口暴力尝试。
     * 撤销其他会话属于会话服务（S-31），本方法不处理。
     */
    public void changePassword(String userId, String oldPassword, String newPassword) {
        StoredCredential stored = findCredentialByUser(userId);
        if (stored == null) {
            throw new IdentityException("account has no credential");
        }
        String key = normalise(stored.loginName());
        if (lockout.isLocked(key)) {
            throw new CredentialException(CredentialException.LOCKED);
        }
        if (!hasher.verify(oldPassword, stored.passwordHash())) {
            lockout.recordFailure(key);
            throw new CredentialException(CredentialException.INVALID_CREDENTIALS);
        }
        lockout.recordSuccess(key);
        if (!CredentialRules.isValidPassword(newPassword, stored.loginName())) {
            throw new IdentityException("password must be 8-32 characters and differ from the login name");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_account SET password_hash = ?, must_change_password = FALSE WHERE user_id = ?")) {
            ps.setString(1, hasher.hash(newPassword));
            ps.setString(2, userId);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("change password failed: " + e.getMessage());
        }
    }

    /** 监护人同意事项（0030 第 9 条）。 */
    public static final java.util.Set<String> CONSENT_PURPOSES = java.util.Set.of("personal-info", "push");

    public record ConsentRecord(String purpose, boolean granted, java.time.Instant occurredAt, String textVersion) {}

    /** 未指明文书版本时记为现行文本 v0（文书正文待律师）。 */
    public static final String DEFAULT_TEXT_VERSION = "v0";
    private static final java.util.regex.Pattern TEXT_VERSION = java.util.regex.Pattern.compile("[A-Za-z0-9._-]{1,16}");

    /**
     * 记录监护人同意或撤回（S-15-g）。须家长账号二次输入口令；口令错误计入失败锁定。
     * 只追加一行，不做实名核验（0030 第 9 条）。
     */
    public void recordConsent(String parentId, String studentId, String purpose, boolean granted, String password) {
        recordConsent(parentId, studentId, purpose, granted, password, null);
    }

    public void recordConsent(String parentId, String studentId, String purpose, boolean granted, String password,
                              String textVersion) {
        String version = textVersion == null || textVersion.isBlank() ? DEFAULT_TEXT_VERSION : textVersion;
        if (!TEXT_VERSION.matcher(version).matches()) {
            throw new IdentityException("textVersion must be 1-16 of letters, digits, . _ -");
        }
        requirePasswordChanged(parentId);
        if (purpose == null || !CONSENT_PURPOSES.contains(purpose)) {
            throw new IdentityException("purpose must be personal-info or push");
        }
        studentLoginNameOf(parentId, studentId);
        confirmParentPassword(parentId, password);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_guardian_consent (parent_id, student_id, purpose, granted, text_version) VALUES (?,?,?,?,?)")) {
            ps.setString(1, parentId);
            ps.setString(2, studentId);
            ps.setString(3, purpose);
            ps.setBoolean(4, granted);
            ps.setString(5, version);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("record consent failed: " + e.getMessage());
        }
    }

    /** 家长二次输入口令确认（同意记录与删除账号数据共用）；口令错误计入失败锁定。 */
    public void confirmParentPassword(String parentId, String password) {
        StoredCredential stored = findCredentialByUser(parentId);
        if (stored == null || stored.kind() != AccountKind.PARENT) {
            throw new IdentityException(IdentityException.FORBIDDEN, "parent credential required");
        }
        String key = normalise(stored.loginName());
        if (lockout.isLocked(key)) {
            throw new CredentialException(CredentialException.LOCKED);
        }
        if (password == null || !hasher.verify(password, stored.passwordHash())) {
            lockout.recordFailure(key);
            throw new CredentialException(CredentialException.INVALID_CREDENTIALS);
        }
        lockout.recordSuccess(key);
    }

    /** 最新一条记录为 granted=false 即视为已撤回；无记录视为未撤回（S-74-d）。 */
    public void requireNotWithdrawn(String studentId, String purpose) {
        if (purpose == null || !CONSENT_PURPOSES.contains(purpose)) {
            throw new IdentityException("purpose must be personal-info or push");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT granted FROM identity_guardian_consent WHERE student_id = ? AND purpose = ? "
                             + "ORDER BY id DESC LIMIT 1")) {
            ps.setString(1, studentId);
            ps.setString(2, purpose);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && !rs.getBoolean(1)) {
                    throw new IdentityException(IdentityException.CONSENT_WITHDRAWN, "guardian withdrew consent: " + purpose);
                }
            }
        } catch (SQLException e) {
            throw new IdentityException("consent check failed: " + e.getMessage());
        }
    }

    /** 查询同意历史（新到旧）。 */
    public java.util.List<ConsentRecord> listConsents(String parentId, String studentId) {
        studentLoginNameOf(parentId, studentId);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT purpose, granted, occurred_at, text_version FROM identity_guardian_consent "
                             + "WHERE student_id = ? ORDER BY id DESC")) {
            ps.setString(1, studentId);
            try (ResultSet rs = ps.executeQuery()) {
                java.util.List<ConsentRecord> out = new java.util.ArrayList<>();
                while (rs.next()) {
                    out.add(new ConsentRecord(rs.getString(1), rs.getBoolean(2), rs.getTimestamp(3).toInstant(), rs.getString(4)));
                }
                return out;
            }
        } catch (SQLException e) {
            throw new IdentityException("list consents failed: " + e.getMessage());
        }
    }

    // ---- 运营人工重置家长口令（identity.md §9.8，S-16-b）----

    static final java.util.Set<String> VERIFY_ITEMS = java.util.Set.of("loginName", "studentLoginName", "createdDate");
    static final int RESET_LIMIT_PER_DAY = 3;
    private static final String TEMP_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
    private final java.security.SecureRandom random = new java.security.SecureRandom();

    /** 建立运营账号（仅内部与测试使用，不开放 HTTP）。 */
    public void registerOperator(String userId, String loginName, String password) {
        if (!CredentialRules.isValidPassword(password, loginName)) {
            throw new IdentityException("password must be 8-32 characters and differ from the login name");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_account (user_id, kind, login_name, password_hash) VALUES (?, 'OPERATOR', ?, ?)")) {
            ps.setString(1, userId);
            ps.setString(2, normalise(loginName));
            ps.setString(3, hasher.hash(password));
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("register operator failed: " + e.getMessage());
        }
    }

    /**
     * 运营重置家长口令，返回一次性临时口令（只在返回值中出现，库内仅存哈希，不写日志与审计）。
     * operatorKind 非 OPERATOR 则记 forbidden 审计并拒绝。
     * 成功后账号标记 must_change_password，解除锁定与失败计数；撤销会话由调用方（控制器）完成。
     */
    public String resetParentPassword(String operatorId, AccountKind operatorKind, String parentId,
                                      String ticketId, java.util.List<String> verifiedItems) {
        java.util.Set<String> items = new java.util.LinkedHashSet<>();
        if (verifiedItems != null) {
            for (String i : verifiedItems) {
                if (i != null && VERIFY_ITEMS.contains(i)) {
                    items.add(i);
                }
            }
        }
        String itemNames = String.join(",", items);
        if (operatorKind != AccountKind.OPERATOR) {
            writeResetAudit(operatorId, parentId, ticketId, itemNames, IdentityException.FORBIDDEN);
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        if (ticketId == null || ticketId.isBlank()) {
            throw new IdentityException("ticketId required");
        }
        if (items.size() < 2) {
            writeResetAudit(operatorId, parentId, ticketId, itemNames, IdentityException.VERIFICATION_INSUFFICIENT);
            throw new IdentityException(IdentityException.VERIFICATION_INSUFFICIENT, "at least two verified items required");
        }
        StoredCredential stored = findCredentialByUser(parentId);
        if (stored == null || stored.kind() != AccountKind.PARENT) {
            writeResetAudit(operatorId, parentId, ticketId, itemNames, IdentityException.NOT_FOUND);
            throw new IdentityException(IdentityException.NOT_FOUND, "parent account not found");
        }
        if (resetsInLastDay(parentId) >= RESET_LIMIT_PER_DAY) {
            writeResetAudit(operatorId, parentId, ticketId, itemNames, IdentityException.RESET_RATE_LIMITED);
            throw new IdentityException(IdentityException.RESET_RATE_LIMITED, "too many resets in 24 hours");
        }
        String temp = generateTemporaryPassword(stored.loginName());
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_account SET password_hash = ?, must_change_password = TRUE WHERE user_id = ?")) {
            ps.setString(1, hasher.hash(temp));
            ps.setString(2, parentId);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("reset password failed");
        }
        lockout.recordSuccess(normalise(stored.loginName()));
        writeResetAudit(operatorId, parentId, ticketId, itemNames, "ok");
        return temp;
    }

    private String generateTemporaryPassword(String loginName) {
        while (true) {
            StringBuilder sb = new StringBuilder(12);
            for (int i = 0; i < 12; i++) {
                sb.append(TEMP_ALPHABET.charAt(random.nextInt(TEMP_ALPHABET.length())));
            }
            if (CredentialRules.isValidPassword(sb.toString(), loginName)) {
                return sb.toString();
            }
        }
    }

    private int resetsInLastDay(String parentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT COUNT(*) FROM identity_password_reset_audit "
                             + "WHERE target_parent_id = ? AND result = 'ok' AND occurred_at > ?")) {
            ps.setString(1, parentId);
            ps.setTimestamp(2, java.sql.Timestamp.from(java.time.Instant.now().minus(java.time.Duration.ofHours(24))));
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getInt(1);
            }
        } catch (SQLException e) {
            throw new IdentityException("reset count failed");
        }
    }

    private void writeResetAudit(String operatorId, String parentId, String ticketId, String items, String result) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "INSERT INTO identity_password_reset_audit "
                             + "(operator_id, target_parent_id, ticket_id, verified_items, result) VALUES (?,?,?,?,?)")) {
            ps.setString(1, operatorId);
            ps.setString(2, parentId == null ? "" : parentId);
            ps.setString(3, ticketId);
            ps.setString(4, items);
            ps.setString(5, result);
            ps.executeUpdate();
        } catch (SQLException e) {
            throw new IdentityException("reset audit failed");
        }
    }

    /** 账号是否仍须先改口令（临时口令登录后）。 */
    public boolean mustChangePassword(String userId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT must_change_password FROM identity_account WHERE user_id = ?")) {
            ps.setString(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getBoolean(1);
            }
        } catch (SQLException e) {
            throw new IdentityException("must-change lookup failed");
        }
    }

    private void requirePasswordChanged(String parentId) {
        if (mustChangePassword(parentId)) {
            throw new IdentityException(IdentityException.PASSWORD_CHANGE_REQUIRED, "password change required");
        }
    }

    private record StoredCredential(String userId, AccountKind kind, String loginName, String passwordHash) {}

    private static String normalise(String loginName) {
        return loginName == null ? "" : loginName.toLowerCase(Locale.ROOT);
    }

    private StoredCredential findCredential(String loginName) {
        if (loginName.isEmpty()) {
            return null;
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT user_id, kind, login_name, password_hash FROM identity_account "
                             + "WHERE login_name = ? AND password_hash IS NOT NULL")) {
            ps.setString(1, loginName);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? readCredential(rs) : null;
            }
        } catch (SQLException e) {
            throw new IdentityException("login lookup failed: " + e.getMessage());
        }
    }

    private StoredCredential findCredentialByUser(String userId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT user_id, kind, login_name, password_hash FROM identity_account "
                             + "WHERE user_id = ? AND password_hash IS NOT NULL")) {
            ps.setString(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? readCredential(rs) : null;
            }
        } catch (SQLException e) {
            throw new IdentityException("credential lookup failed: " + e.getMessage());
        }
    }

    private static StoredCredential readCredential(ResultSet rs) throws SQLException {
        return new StoredCredential(rs.getString(1), AccountKind.valueOf(rs.getString(2)),
                rs.getString(3), rs.getString(4));
    }

    /** 登记母账号。seatLimit 为 null 表示家长账号，否则为班级或机构。 */
    public void registerParent(String userId, Integer seatLimit) {
        AccountKind kind = seatLimit == null ? AccountKind.PARENT : AccountKind.CLASS_OR_INSTITUTION;
        try (Connection c = dataSource.getConnection()) {
            c.setAutoCommit(false);
            try {
                insertAccount(c, userId, kind, null, null, seatLimit);
                try (PreparedStatement ps = c.prepareStatement(
                        "INSERT INTO identity_entitlement (parent_id, paid, trial_active) VALUES (?, FALSE, FALSE)")) {
                    ps.setString(1, userId);
                    ps.executeUpdate();
                }
                c.commit();
            } catch (SQLException e) {
                c.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new IdentityException("register parent failed: " + e.getMessage());
        }
    }

    /**
     * 由母账号创建学生账号，占用一个席位。登录名全局唯一（0028 第 3 条）。
     * 未设置口令的学生不能登录，须由母账号调用 {@link #resetStudentPassword} 设置。
     */
    public void createStudent(String parentId, String studentId, String loginName) {
        createStudent(parentId, studentId, loginName, null);
    }

    /**
     * 由母账号创建学生账号并设置初始口令（identity.md §8.1，口令由家长设置）。
     * password 为 null 时只建账号，不能登录，直到母账号设置口令。
     */
    public void createStudent(String parentId, String studentId, String rawLoginName, String password) {
        requirePasswordChanged(parentId);
        String loginName = rawLoginName == null ? null : rawLoginName.toLowerCase(Locale.ROOT);
        if (!CredentialRules.isStudentLoginName(loginName)) {
            throw new IdentityException("login name must be 4-16 lowercase letters or digits");
        }
        if (password != null && !CredentialRules.isValidStudentPassword(password, loginName)) {
            throw new IdentityException("password must be 6-32 characters and differ from the login name");
        }
        try (Connection c = dataSource.getConnection()) {
            c.setAutoCommit(false);
            try {
                Integer seatLimit = lockParent(c, parentId);
                AccountKind parentKind = kindOf(c, parentId);
                if (parentKind == AccountKind.STUDENT) {
                    throw new IdentityException(IdentityException.FORBIDDEN, "students cannot create students");
                }
                int limit = seatLimit != null ? seatLimit : maxStudentsPerParent;
                if (countSeats(c, parentId) >= limit) {
                    throw new IdentityException(IdentityException.NO_SEAT, "no seat left for this account");
                }
                insertAccount(c, studentId, AccountKind.STUDENT, loginName, parentId, null);
                if (password != null) {
                    updatePasswordHash(c, studentId, hasher.hash(password));
                }
                c.commit();
            } catch (IdentityException e) {
                c.rollback();
                throw e;
            } catch (SQLException e) {
                c.rollback();
                if ("23000".equals(e.getSQLState())) {
                    throw new IdentityException(IdentityException.LOGIN_NAME_TAKEN, "login name already in use");
                }
                throw new IdentityException("create student failed: " + e.getMessage());
            }
        } catch (SQLException e) {
            throw new IdentityException("connection failed: " + e.getMessage());
        }
    }

    /**
     * 母账号为所属学生设置或重置口令（identity.md §8.2 resetStudentPassword）。
     *
     * 只能由所属母账号发起：学生账号不能自行修改口令（§8.4 第 1 条）。
     * 调用方须先由会话服务确认 parentId 为当前母账号会话（S-31），本方法只校验归属关系。
     * 重置不计入登录失败次数，也不解除已有的登录锁定。
     */
    public void resetStudentPassword(String parentId, String studentId, String newPassword) {
        requirePasswordChanged(parentId);
        String loginName = studentLoginNameOf(parentId, studentId);
        if (!CredentialRules.isValidStudentPassword(newPassword, loginName)) {
            throw new IdentityException("password must be 6-32 characters and differ from the login name");
        }
        try (Connection c = dataSource.getConnection()) {
            updatePasswordHash(c, studentId, hasher.hash(newPassword));
        } catch (SQLException e) {
            throw new IdentityException("reset student password failed: " + e.getMessage());
        }
    }

    /** 返回学生的登录名；学生不属于该母账号时抛出。 */
    private String studentLoginNameOf(String parentId, String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT login_name FROM identity_account WHERE user_id = ? AND parent_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, studentId);
            ps.setString(2, parentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "student does not belong to this parent");
                }
                return rs.getString(1);
            }
        } catch (SQLException e) {
            throw new IdentityException("student lookup failed: " + e.getMessage());
        }
    }

    private static void updatePasswordHash(Connection c, String studentId, String passwordHash) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "UPDATE identity_account SET password_hash = ? WHERE user_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, passwordHash);
            ps.setString(2, studentId);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "student not found");
            }
        }
    }

    /** 解除母子关系并释放席位。学生账号保留。 */
    public void unlink(String parentId, String studentId) {
        requirePasswordChanged(parentId);
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_account SET parent_id = NULL WHERE user_id = ? AND parent_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, studentId);
            ps.setString(2, parentId);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "student does not belong to this parent");
            }
        } catch (SQLException e) {
            throw new IdentityException("unlink failed: " + e.getMessage());
        }
    }

    private static final java.util.Set<String> STAGES = java.util.Set.of("primary", "junior", "senior");

    /** 设置学生学段（primary、junior、senior）；传 null 表示清除。只能用于学生账号。 */
    public void setStage(String studentId, String stage) {
        if (stage != null && !STAGES.contains(stage)) {
            throw new IdentityException("stage must be primary, junior or senior");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "UPDATE identity_account SET stage = ? WHERE user_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, stage);
            ps.setString(2, studentId);
            if (ps.executeUpdate() == 0) {
                throw new IdentityException(IdentityException.NOT_FOUND, "student not found");
            }
        } catch (SQLException e) {
            throw new IdentityException("set stage failed: " + e.getMessage());
        }
    }

    /** 读取学生学段；未设置返回 null。 */
    public String getStage(String studentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT stage FROM identity_account WHERE user_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, studentId);
            try (java.sql.ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "student not found");
                }
                return rs.getString(1);
            }
        } catch (SQLException e) {
            throw new IdentityException("get stage failed: " + e.getMessage());
        }
    }

    /** 母账号设置或更正所属学生的出生年份（§10.2）。合法范围：当前年份 − 100 至当前年份。写审计。 */
    public void setBirthYear(String parentId, String studentId, int birthYear) {
        requirePasswordChanged(parentId);
        setBirthYear(parentId, studentId, birthYear, java.time.Year.now().getValue());
    }

    void setBirthYear(String parentId, String studentId, int birthYear, int currentYear) {
        if (birthYear < currentYear - 100 || birthYear > currentYear) {
            throw new IdentityException("birthYear out of range");
        }
        try (Connection c = dataSource.getConnection()) {
            c.setAutoCommit(false);
            try {
                try (PreparedStatement ps = c.prepareStatement(
                        "UPDATE identity_account SET birth_year = ? WHERE user_id = ? AND parent_id = ? AND kind = 'STUDENT'")) {
                    ps.setInt(1, birthYear);
                    ps.setString(2, studentId);
                    ps.setString(3, parentId);
                    if (ps.executeUpdate() == 0) {
                        throw new IdentityException(IdentityException.NOT_FOUND, "student does not belong to this parent");
                    }
                }
                try (PreparedStatement ps = c.prepareStatement(
                        "INSERT INTO identity_birth_year_audit (operator_id, target_id) VALUES (?, ?)")) {
                    ps.setString(1, parentId);
                    ps.setString(2, studentId);
                    ps.executeUpdate();
                }
                c.commit();
            } catch (RuntimeException | SQLException e) {
                c.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new IdentityException("set birth year failed: " + e.getMessage());
        }
    }

    /** 年龄段判定（§10.1）：只在服务端完成。 */
    public MinorState getMinorState(String userId) {
        return getMinorState(userId, java.time.Year.now().getValue());
    }

    MinorState getMinorState(String userId, int currentYear) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT kind, birth_year FROM identity_account WHERE user_id = ?")) {
            ps.setString(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "unknown account: " + userId);
                }
                if (AccountKind.valueOf(rs.getString(1)) != AccountKind.STUDENT) {
                    return new MinorState(userId, false, "adult", java.util.List.of());
                }
                int year = rs.getInt(2);
                if (rs.wasNull()) {
                    return new MinorState(userId, true, "default", MinorState.MINOR_RESTRICTIONS);
                }
                // 年份差保守计算：宁可多判，不少判
                boolean minor = currentYear - year <= 16;
                return new MinorState(userId, minor, "birthYear",
                        minor ? MinorState.MINOR_RESTRICTIONS : java.util.List.of());
            }
        } catch (SQLException e) {
            throw new IdentityException("get minor state failed: " + e.getMessage());
        }
    }

    /** 后台配置的时长数值（S-46-b）。无默认值。 */
    public record PlaytimeConfig(int dailyLimitMinutes, int reminderLeadMinutes) {}

    /** 运营设置全局时长配置。校验同客户端 PlaytimeConfig：上限 > 0，0 <= 提前量 < 上限。 */
    public void setPlaytimeConfig(String operatorId, AccountKind operatorKind, int dailyLimitMinutes, int reminderLeadMinutes) {
        if (operatorKind != AccountKind.OPERATOR) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        if (dailyLimitMinutes <= 0 || reminderLeadMinutes < 0 || reminderLeadMinutes >= dailyLimitMinutes) {
            throw new IdentityException("invalid playtime config");
        }
        try (Connection c = dataSource.getConnection()) {
            try (PreparedStatement up = c.prepareStatement(
                    "UPDATE identity_playtime_config SET daily_limit_minutes = ?, reminder_lead_minutes = ?, "
                            + "updated_by = ?, updated_at = CURRENT_TIMESTAMP(3) WHERE id = 1")) {
                up.setInt(1, dailyLimitMinutes);
                up.setInt(2, reminderLeadMinutes);
                up.setString(3, operatorId);
                if (up.executeUpdate() > 0) {
                    return;
                }
            }
            try (PreparedStatement ins = c.prepareStatement(
                    "INSERT INTO identity_playtime_config (id, daily_limit_minutes, reminder_lead_minutes, updated_by) "
                            + "VALUES (1, ?, ?, ?)")) {
                ins.setInt(1, dailyLimitMinutes);
                ins.setInt(2, reminderLeadMinutes);
                ins.setString(3, operatorId);
                ins.executeUpdate();
            }
        } catch (SQLException e) {
            throw new IdentityException("set playtime config failed: " + e.getMessage());
        }
    }

    /**
     * 按用户下发时长配置：账号不存在、不是带 playtime_limit 的未成年人、或后台尚未配置，一律 NOT_FOUND
     * （客户端据此不提醒，不自行假设数值）。
     */
    public PlaytimeConfig getPlaytimeConfig(String userId) {
        MinorState state = getMinorState(userId);
        if (!state.restrictions().contains("playtime_limit")) {
            throw new IdentityException(IdentityException.NOT_FOUND, "no playtime limit for account");
        }
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT daily_limit_minutes, reminder_lead_minutes FROM identity_playtime_config WHERE id = 1");
             ResultSet rs = ps.executeQuery()) {
            if (!rs.next()) {
                throw new IdentityException(IdentityException.NOT_FOUND, "playtime config not set");
            }
            return new PlaytimeConfig(rs.getInt(1), rs.getInt(2));
        } catch (SQLException e) {
            throw new IdentityException("get playtime config failed: " + e.getMessage());
        }
    }

    /** 名下学生（成长一页家长视图用，S-51-b）；只含 userId 与登录名，不含其他个人信息。 */
    public record LinkedStudent(String userId, String loginName) {}

    /** 列出母账号名下已关联的学生，按 userId 排序。 */
    public java.util.List<LinkedStudent> listLinkedStudents(String parentId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT user_id, login_name FROM identity_account WHERE parent_id = ? AND kind = 'STUDENT' ORDER BY user_id")) {
            ps.setString(1, parentId);
            try (ResultSet rs = ps.executeQuery()) {
                java.util.List<LinkedStudent> out = new java.util.ArrayList<>();
                while (rs.next()) {
                    String login = rs.getString(2);
                    out.add(new LinkedStudent(rs.getString(1), login == null ? "" : login));
                }
                return out;
            }
        } catch (SQLException e) {
            throw new IdentityException("list students failed: " + e.getMessage());
        }
    }

    /** 已占用的席位数。 */
    public int seatsUsed(String parentId) {
        try (Connection c = dataSource.getConnection()) {
            return countSeats(c, parentId);
        } catch (SQLException e) {
            throw new IdentityException("seat count failed: " + e.getMessage());
        }
    }

    /** 设置母账号的权益。 */
    public void setEntitlement(String parentId, Entitlement entitlement) {
        try (Connection c = dataSource.getConnection()) {
            if (kindOf(c, parentId) == AccountKind.STUDENT) {
                throw new IdentityException("entitlement belongs to a parent account");
            }
            try (PreparedStatement ps = c.prepareStatement(
                    "UPDATE identity_entitlement SET paid = ?, trial_active = ? WHERE parent_id = ?")) {
                ps.setBoolean(1, entitlement.paid());
                ps.setBoolean(2, entitlement.trialActive());
                ps.setString(3, parentId);
                ps.executeUpdate();
            }
        } catch (SQLException e) {
            throw new IdentityException("set entitlement failed: " + e.getMessage());
        }
    }

    /** 查询权益。学生返回其母账号的权益。 */
    public Entitlement getEntitlement(String userId) {
        try (Connection c = dataSource.getConnection();
             PreparedStatement ps = c.prepareStatement(
                     "SELECT e.paid, e.trial_active FROM identity_account a "
                             + "JOIN identity_entitlement e ON e.parent_id = "
                             + "CASE WHEN a.kind = 'STUDENT' THEN a.parent_id ELSE a.user_id END "
                             + "WHERE a.user_id = ?")) {
            ps.setString(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return Entitlement.NONE;
                }
                return new Entitlement(rs.getBoolean(1), rs.getBoolean(2));
            }
        } catch (SQLException e) {
            throw new IdentityException("get entitlement failed: " + e.getMessage());
        }
    }

    private static void insertAccount(Connection c, String userId, AccountKind kind,
                                      String loginName, String parentId, Integer seatLimit) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "INSERT INTO identity_account (user_id, kind, login_name, parent_id, seat_limit) VALUES (?, ?, ?, ?, ?)")) {
            ps.setString(1, userId);
            ps.setString(2, kind.name());
            ps.setString(3, loginName);
            ps.setString(4, parentId);
            if (seatLimit == null) {
                ps.setNull(5, java.sql.Types.INTEGER);
            } else {
                ps.setInt(5, seatLimit);
            }
            ps.executeUpdate();
        }
    }

    /** 对父账号加行锁并返回其席位上限（家长账号为 null）。 */
    private static Integer lockParent(Connection c, String parentId) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT seat_limit FROM identity_account WHERE user_id = ? FOR UPDATE")) {
            ps.setString(1, parentId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "unknown account: " + parentId);
                }
                int value = rs.getInt(1);
                return rs.wasNull() ? null : value;
            }
        }
    }

    private static AccountKind kindOf(Connection c, String userId) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement("SELECT kind FROM identity_account WHERE user_id = ?")) {
            ps.setString(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new IdentityException(IdentityException.NOT_FOUND, "unknown account: " + userId);
                }
                return AccountKind.valueOf(rs.getString(1));
            }
        }
    }

    private static int countSeats(Connection c, String parentId) throws SQLException {
        try (PreparedStatement ps = c.prepareStatement(
                "SELECT COUNT(*) FROM identity_account WHERE parent_id = ? AND kind = 'STUDENT'")) {
            ps.setString(1, parentId);
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getInt(1);
            }
        }
    }
}
