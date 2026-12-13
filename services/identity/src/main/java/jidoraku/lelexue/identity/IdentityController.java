package jidoraku.lelexue.identity;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RequestMapping;

import java.util.Map;

/** 身份服务的内网接口（#23）。仅内网可达，服务间调用须带服务密钥（ai-gateway §8、0015 第一条，见 ServiceKeyFilter）。 */
@RestController
@RequestMapping("/api/identity")
public class IdentityController {

    public record RegisterParentRequest(String userId, Integer seatLimit) {}
    /** password 可空：为空时学生建好但不能登录，直到母账号设置口令。 */
    public record CreateStudentRequest(String studentId, String loginName, String password) {}
    public record StudentPasswordRequest(String password) {}
    public record EntitlementRequest(boolean paid, boolean trialActive) {}
    public record EntitlementResponse(boolean paid, boolean trialActive, boolean active) {}

    private final IdentityService service;
    private final SessionService sessions;
    /** 学生登录上线开关（S-17-d，0028 第 2 条：2027-01-02 开放；上线前须 S-28 法务复核）。生产默认关闭。 */
    private final boolean studentLoginEnabled;

    public IdentityController(IdentityService service, SessionService sessions,
                              @org.springframework.beans.factory.annotation.Value("${identity.student-login-enabled:false}")
                              boolean studentLoginEnabled) {
        this.service = service;
        this.sessions = sessions;
        this.studentLoginEnabled = studentLoginEnabled;
    }

    @PostMapping("/parents")
    @ResponseStatus(HttpStatus.CREATED)
    public Map<String, String> registerParent(@RequestBody RegisterParentRequest body) {
        service.registerParent(body.userId(), body.seatLimit());
        return Map.of("userId", body.userId());
    }

    @PostMapping("/parents/{parentId}/students")
    @ResponseStatus(HttpStatus.CREATED)
    public Map<String, String> createStudent(@PathVariable String parentId, @RequestBody CreateStudentRequest body) {
        service.createStudent(parentId, body.studentId(), body.loginName(), body.password());
        return Map.of("userId", body.studentId());
    }

    /** 母账号设置或重置所属学生的口令（只能由母账号会话调用，会话校验见 S-31）。 */
    @PostMapping("/parents/{parentId}/students/{studentId}/password")
    public Map<String, String> resetStudentPassword(@PathVariable String parentId, @PathVariable String studentId,
                                                    @RequestBody StudentPasswordRequest body) {
        service.resetStudentPassword(parentId, studentId, body.password());
        return Map.of("studentId", studentId);
    }

    @PostMapping("/parents/{parentId}/students/{studentId}/unlink")
    public Map<String, String> unlink(@PathVariable String parentId, @PathVariable String studentId) {
        service.unlink(parentId, studentId);
        return Map.of("studentId", studentId);
    }

    public record BirthYearRequest(int birthYear) {}

    /** 母账号设置或更正学生出生年份（S-36-b，identity.md §10.2）。 */
    @PutMapping("/parents/{parentId}/students/{studentId}/profile")
    public Map<String, String> updateProfile(@PathVariable String parentId, @PathVariable String studentId,
                                             @RequestBody BirthYearRequest body) {
        service.setBirthYear(parentId, studentId, body.birthYear());
        return Map.of("studentId", studentId);
    }

    /** 未成年人模式状态（S-36-b）。 */
    @GetMapping("/accounts/{userId}/minor-state")
    public MinorState minorState(@PathVariable String userId) {
        return service.getMinorState(userId);
    }

    public record PlaytimeConfigRequest(int dailyLimitMinutes, int reminderLeadMinutes) {}

    /** 防沉迷时长配置下发（S-46-b）：无限制账号或后台未配置返回 204，客户端按「不提醒」处理。 */
    @GetMapping("/accounts/{userId}/playtime-config")
    public ResponseEntity<IdentityService.PlaytimeConfig> playtimeConfig(@PathVariable String userId) {
        return service.getPlaytimeConfig(userId)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.noContent().build());
    }

    /** 运营后台设置时长配置（须运营会话令牌）。 */
    @PutMapping("/admin/playtime-config")
    public Map<String, Integer> setPlaytimeConfig(
            @RequestHeader(value = "X-Lelexue-Operator-Token", required = false) String token,
            @RequestBody PlaytimeConfigRequest body) {
        SessionService.Session operator;
        try {
            operator = sessions.validate(token);
        } catch (CredentialException e) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        if (operator.kind() != AccountKind.OPERATOR) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        service.setPlaytimeConfig(operator.userId(), body.dailyLimitMinutes(), body.reminderLeadMinutes());
        return Map.of("dailyLimitMinutes", body.dailyLimitMinutes(), "reminderLeadMinutes", body.reminderLeadMinutes());
    }

    @GetMapping("/parents/{parentId}/seats")
    public Map<String, Integer> seats(@PathVariable String parentId) {
        return Map.of("used", service.seatsUsed(parentId));
    }

    @PutMapping("/parents/{parentId}/entitlement")
    public Map<String, String> setEntitlement(@PathVariable String parentId, @RequestBody EntitlementRequest body) {
        service.setEntitlement(parentId, new Entitlement(body.paid(), body.trialActive()));
        return Map.of("parentId", parentId);
    }

    @GetMapping("/accounts/{userId}/entitlement")
    public EntitlementResponse entitlement(@PathVariable String userId) {
        Entitlement e = service.getEntitlement(userId);
        return new EntitlementResponse(e.paid(), e.trialActive(), e.active());
    }

    public record CredentialRequest(String loginName, String password) {}
    public record LoginRequest(String type, String loginName, String password) {}
    public record ChangePasswordRequest(String oldPassword, String newPassword, String keepSessionToken) {}
    public record LoginResponse(String userId, String kind, String sessionToken, String expiresAt, boolean mustChangePassword, String stage) {}
    public record ResetPasswordRequest(String ticketId, java.util.List<String> verifiedItems) {}
    public record SessionRequest(String sessionToken) {}

    /** 为家长账号设置登录名与口令（只能设置一次）。 */
    @PostMapping("/parents/{parentId}/credential")
    public Map<String, String> setParentCredential(@PathVariable String parentId, @RequestBody CredentialRequest body) {
        service.setParentCredential(parentId, body.loginName(), body.password());
        return Map.of("userId", parentId);
    }

    /** 账号加口令登录。成功返回 UserId 与账号类型；同时签发会话令牌（S-31-a）。 */
    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody LoginRequest body, jakarta.servlet.http.HttpServletRequest request) {
        if (!studentLoginEnabled && "student".equalsIgnoreCase(body.type())) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("error", "student_login_closed"));
        }
        IdentityService.LoginResult result = service.login(
                body.loginName(), body.password(), body.type(), request.getRemoteAddr());
        SessionService.Session session = sessions.issue(result.userId(), result.kind());
        return ResponseEntity.ok(new LoginResponse(result.userId(), result.kind().name(), session.token(),
                session.expiresAt().toString(), service.mustChangePassword(result.userId()),
                stageOf(result.userId(), result.kind().name())));
    }

    /** 刷新会话：旧令牌作废，返回新令牌（S-31-a）。 */
    @PostMapping("/sessions/refresh")
    public LoginResponse refresh(@RequestBody SessionRequest body) {
        SessionService.Session session = sessions.refresh(body.sessionToken());
        return new LoginResponse(session.userId(), session.kind().name(), session.token(), session.expiresAt().toString(),
                service.mustChangePassword(session.userId()), stageOf(session.userId(), session.kind().name()));
    }

    /** 学生返回已设置的学段，家长或未设置为 null（S-19-c）。 */
    private String stageOf(String userId, String kind) {
        return "STUDENT".equals(kind) ? service.getStage(userId) : null;
    }

    /** 登出：撤销令牌，幂等。 */
    @PostMapping("/sessions/logout")
    public Map<String, String> logout(@RequestBody SessionRequest body) {
        sessions.logout(body.sessionToken());
        return Map.of("status", "ok");
    }

    /** 修改口令，必须提供旧口令。 */
    @PostMapping("/accounts/{userId}/password")
    public Map<String, String> changePassword(@PathVariable String userId, @RequestBody ChangePasswordRequest body) {
        service.changePassword(userId, body.oldPassword(), body.newPassword());
        // S-15-e：口令改成功后撤销其他会话；keepSessionToken 可选，用于保留当前会话。
        sessions.revokeAll(userId, body.keepSessionToken());
        return Map.of("userId", userId);
    }

    /**
     * 运营后台人工重置家长口令（§9.8）。须带运营会话令牌（X-Lelexue-Operator-Token）；
     * 家长、学生会话一律 forbidden。临时口令只在本响应出现一次。
     */
    @PostMapping("/admin/parents/{parentId}/password-reset")
    public Map<String, String> resetParentPassword(@PathVariable String parentId,
                                                   @RequestHeader(value = "X-Lelexue-Operator-Token", required = false) String token,
                                                   @RequestBody ResetPasswordRequest body) {
        SessionService.Session operator;
        try {
            operator = sessions.validate(token);
        } catch (CredentialException e) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        String temp = service.resetParentPassword(operator.userId(), operator.kind(), parentId,
                body.ticketId(), body.verifiedItems());
        sessions.revokeAll(parentId, null);
        return Map.of("temporaryPassword", temp);
    }

    public record ConsentRequest(String purpose, boolean granted, String password) {}

    /** 监护人同意（S-15-g）：二次确认须带家长口令。 */
    @PostMapping("/parents/{parentId}/students/{studentId}/consent")
    @ResponseStatus(HttpStatus.CREATED)
    public Map<String, Object> recordConsent(@PathVariable String parentId, @PathVariable String studentId,
                                             @RequestBody ConsentRequest body) {
        service.recordConsent(parentId, studentId, body.purpose(), body.granted(), body.password());
        return Map.of("studentId", studentId, "purpose", body.purpose(), "granted", body.granted());
    }

    @GetMapping("/parents/{parentId}/students/{studentId}/consent")
    public Map<String, Object> listConsents(@PathVariable String parentId, @PathVariable String studentId) {
        return Map.of("records", service.listConsents(parentId, studentId));
    }

    @ExceptionHandler(CredentialException.class)
    public ResponseEntity<Map<String, String>> onCredentialError(CredentialException e) {
        HttpStatus status = CredentialException.LOCKED.equals(e.getCode())
                ? HttpStatus.LOCKED
                : HttpStatus.UNAUTHORIZED;
        return ResponseEntity.status(status).body(Map.of("error", e.getCode()));
    }

    @ExceptionHandler(IdentityException.class)
    public ResponseEntity<Map<String, String>> onError(IdentityException e) {
        HttpStatus status = switch (e.getCode()) {
            case IdentityException.LOGIN_NAME_TAKEN, IdentityException.NO_SEAT -> HttpStatus.CONFLICT;
            case IdentityException.FORBIDDEN, IdentityException.PASSWORD_CHANGE_REQUIRED -> HttpStatus.FORBIDDEN;
            case IdentityException.RESET_RATE_LIMITED -> HttpStatus.TOO_MANY_REQUESTS;
            case IdentityException.NOT_FOUND -> HttpStatus.NOT_FOUND;
            default -> HttpStatus.BAD_REQUEST;
        };
        return ResponseEntity.status(status).body(Map.of("error", e.getCode(), "message", e.getMessage()));
    }
}
