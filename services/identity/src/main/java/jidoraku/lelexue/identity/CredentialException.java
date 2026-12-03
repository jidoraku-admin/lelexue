package jidoraku.lelexue.identity;

/**
 * 登录与改口令的凭证错误。code 为对外返回的错误码（identity.md §8.3、§9.4）：
 * - invalid_credentials：账号不存在与口令错误一律返回此码，不泄露账号是否存在。
 * - locked：连续失败达到上限，锁定期间的正确口令同样返回此码。
 */
public class CredentialException extends IdentityException {

    public static final String INVALID_CREDENTIALS = "invalid_credentials";
    public static final String LOCKED = "locked";

    private final String code;

    public CredentialException(String code) {
        super(code);
        this.code = code;
    }

    public String getCode() {
        return code;
    }
}
