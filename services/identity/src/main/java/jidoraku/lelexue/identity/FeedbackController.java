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
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/** 纠错评价接口（S-72-a，决定 0092）。仍须服务密钥（ServiceKeyFilter）。 */
@RestController
@RequestMapping("/api/identity")
public class FeedbackController {

    static final String OPERATOR_HEADER = "X-Lelexue-Operator-Token";

    public record DecisionRequest(String decision, String note, String owner) {}

    private final FeedbackService feedback;
    private final SessionService sessions;

    public FeedbackController(FeedbackService feedback, SessionService sessions) {
        this.feedback = feedback;
        this.sessions = sessions;
    }

    /** 学生、家长或老师提交；身份由会话账号类型决定，不信任 body。重复提交返回 200 且 duplicate=true。 */
    @PostMapping("/feedback")
    public ResponseEntity<Map<String, Object>> submit(
            @RequestHeader(value = IdentityController.SESSION_HEADER, required = false) String token,
            @RequestBody FeedbackService.Submission body) {
        SessionService.Session s = sessions.validate(token);
        FeedbackService.Receipt r = feedback.submit(s.userId(), s.kind(), body);
        return ResponseEntity.status(r.duplicate() ? HttpStatus.OK : HttpStatus.CREATED)
                .body(Map.of("id", r.id(), "duplicate", r.duplicate()));
    }

    @GetMapping("/admin/feedback")
    public Map<String, Object> list(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String subject,
            @RequestParam(required = false) String category,
            @RequestParam(name = "submitter_role", required = false) String submitterRole,
            @RequestParam(defaultValue = "1") int page) {
        return feedback.list(operator(token).kind(), status, subject, category, submitterRole, page);
    }

    @PutMapping("/admin/feedback/{id}/decision")
    public Map<String, Object> decide(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @PathVariable long id, @RequestBody DecisionRequest body) {
        SessionService.Session op = operator(token);
        feedback.decide(op.userId(), op.kind(), id, body.decision(), body.note(), body.owner());
        return Map.of("id", id, "status", body.decision());
    }

    @GetMapping("/admin/feedback/adopted")
    public Map<String, Object> adopted(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @RequestParam(required = false) String status) {
        return feedback.adopted(operator(token).kind(), status);
    }

    @PutMapping("/admin/feedback/{id}/done")
    public Map<String, Object> done(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token, @PathVariable long id) {
        SessionService.Session op = operator(token);
        feedback.done(op.userId(), op.kind(), id);
        return Map.of("id", id, "status", "done");
    }

    /** 运营令牌无效一律 403（同 playtime-config）。 */
    private SessionService.Session operator(String token) {
        try {
            return sessions.validate(token);
        } catch (CredentialException e) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
    }

    @ExceptionHandler(CredentialException.class)
    public ResponseEntity<Map<String, String>> onCredentialError(CredentialException e) {
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", e.getCode()));
    }

    @ExceptionHandler(IdentityException.class)
    public ResponseEntity<Map<String, String>> onError(IdentityException e) {
        HttpStatus status = switch (e.getCode()) {
            case IdentityException.FORBIDDEN -> HttpStatus.FORBIDDEN;
            case IdentityException.NOT_FOUND -> HttpStatus.NOT_FOUND;
            case FeedbackService.DAILY_LIMIT -> HttpStatus.TOO_MANY_REQUESTS;
            default -> HttpStatus.BAD_REQUEST;
        };
        return ResponseEntity.status(status).body(Map.of("error", e.getCode(), "message", e.getMessage()));
    }
}
