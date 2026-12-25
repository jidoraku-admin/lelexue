package jidoraku.lelexue.identity;

/** 身份服务的业务错误（规则违反或账号不存在）。错误码见 identity.md §8.5。 */
public class IdentityException extends RuntimeException {

    public static final String BAD_REQUEST = "bad_request";
    public static final String LOGIN_NAME_TAKEN = "login_name_taken";
    public static final String NO_SEAT = "no_seat";
    public static final String FORBIDDEN = "forbidden";
    public static final String NOT_FOUND = "not_found";
    public static final String VERIFICATION_INSUFFICIENT = "verification_insufficient";
    public static final String RESET_RATE_LIMITED = "reset_rate_limited";
    public static final String PASSWORD_CHANGE_REQUIRED = "password_change_required";
    /** 监护人已撤回该事项的同意（S-74-d）。 */
    public static final String CONSENT_WITHDRAWN = "consent_withdrawn";

    private final String code;

    public IdentityException(String message) {
        this(BAD_REQUEST, message);
    }

    public IdentityException(String code, String message) {
        super(message);
        this.code = code;
    }

    public String getCode() {
        return code;
    }
}
