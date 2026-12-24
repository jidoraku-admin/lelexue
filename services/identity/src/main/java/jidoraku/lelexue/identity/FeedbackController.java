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

import java.util.List;
import java.util.Map;

/** 纠错评价入口接口（S-72-a，feedback.md §2）。仍须服务密钥（ServiceKeyFilter）。 */
@RestController
@RequestMapping("/api/identity")
public class FeedbackController {

    private static final String OPERATOR_HEADER = "X-Lelexue-Operator-Token";

    public record DecisionRequest(String decision, String note, String owner) {}

    private final FeedbackService feedback;
    private final SessionService sessions;

    public FeedbackController(FeedbackService feedback, SessionService sessions) {
        this.feedback = feedback;
        this.sessions = sessions;
    }

    /** 非运营会话、无令牌、令牌无效一律 403。 */
    private SessionService.Session operator(String token) {
        SessionService.Session s;
        try {
            s = sessions.validate(token);
        } catch (CredentialException e) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        if (s.kind() != AccountKind.OPERATOR) {
            throw new IdentityException(IdentityException.FORBIDDEN, "operator role required");
        }
        return s;
    }

    /** 学生、家长或老师会话提交；新增回 201 {id}，重复回 200 {id}（已收到，不新增）。 */
    @PostMapping("/feedback")
    public ResponseEntity<Map<String, Object>> submit(
            @RequestHeader(value = IdentityController.SESSION_HEADER, required = false) String token,
            @RequestBody FeedbackService.SubmitRequest body) {
        SessionService.Session s = sessions.validate(token);
        FeedbackService.SubmitResult r = feedback.submit(s.userId(), s.kind(), body);
        return ResponseEntity.status(r.duplicate() ? HttpStatus.OK : HttpStatus.CREATED).body(Map.of("id", r.id()));
    }

    @GetMapping("/admin/feedback")
    public FeedbackService.AdminPage list(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) String subject,
            @RequestParam(required = false) String category,
            @RequestParam(name = "submitter_role", required = false) String submitterRole,
            @RequestParam(defaultValue = "1") int page) {
        SessionService.Session op = operator(token);
        return feedback.list(op.kind(), status, subject, category, submitterRole, page);
    }

    @GetMapping("/admin/feedback/adopted")
    public Map<String, List<FeedbackService.AdminItem>> adopted(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @RequestParam(defaultValue = "adopted") String status) {
        SessionService.Session op = operator(token);
        return Map.of("items", feedback.adopted(op.kind(), status));
    }

    @PutMapping("/admin/feedback/{id}/decision")
    public Map<String, Object> decide(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token,
            @PathVariable long id, @RequestBody DecisionRequest body) {
        SessionService.Session op = operator(token);
        feedback.decide(op.kind(), op.userId(), id, body.decision(), body.note(), body.owner());
        return Map.of("id", id, "status", body.decision());
    }

    @PutMapping("/admin/feedback/{id}/done")
    public Map<String, Object> done(
            @RequestHeader(value = OPERATOR_HEADER, required = false) String token, @PathVariable long id) {
        SessionService.Session op = operator(token);
        feedback.markDone(op.kind(), op.userId(), id);
        return Map.of("id", id, "status", "done");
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
            case FeedbackService.RATE_LIMITED -> HttpStatus.TOO_MANY_REQUESTS;
            default -> HttpStatus.BAD_REQUEST;
        };
        return ResponseEntity.status(status).body(Map.of("error", e.getCode(), "message", e.getMessage()));
    }
}
