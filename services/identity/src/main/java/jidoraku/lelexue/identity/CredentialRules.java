package jidoraku.lelexue.identity;

import java.util.regex.Pattern;

/**
 * 登录凭证规则（docs/architecture/shared/identity.md §9.1，依据 0019、0020）。
 *
 * - 家长登录名：6–20 位小写字母与数字，且至少含一个字母。
 * - 学生登录名：4–16 位小写字母与数字（§1），由家长设置。
 * - 口令：8–32 位，不得与登录名相同。
 */
public final class CredentialRules {

    static final int PASSWORD_MIN = 8;
    static final int STUDENT_PASSWORD_MIN = 6;
    static final int PASSWORD_MAX = 32;

    private static final Pattern PARENT_LOGIN_NAME = Pattern.compile("^(?=.*[a-z])[a-z0-9]{6,20}$");
    private static final Pattern STUDENT_LOGIN_NAME = Pattern.compile("^[a-z0-9]{4,16}$");

    private CredentialRules() {}

    public static boolean isParentLoginName(String loginName) {
        return loginName != null && PARENT_LOGIN_NAME.matcher(loginName).matches();
    }

    /** 保留词（identity.md §8.5），学生登录名不可使用。 */
    private static final java.util.Set<String> RESERVED = java.util.Set.of("admin", "root", "system", "support", "test");

    public static boolean isStudentLoginName(String loginName) {
        return loginName != null && STUDENT_LOGIN_NAME.matcher(loginName).matches()
                && !RESERVED.contains(loginName);
    }

    /** 口令长度 8–32，且不得与登录名相同。 */
    public static boolean isValidPassword(String password, String loginName) {
        return isValidPassword(password, loginName, PASSWORD_MIN);
    }

    /**
     * 学生口令：6–32 位，不得与登录名相同（identity.md §8.1，由家长设置）。
     * 与家长口令的 8 位下限不同，依据 §8.1 的写法。
     */
    public static boolean isValidStudentPassword(String password, String loginName) {
        return isValidPassword(password, loginName, STUDENT_PASSWORD_MIN);
    }

    private static boolean isValidPassword(String password, String loginName, int minLength) {
        if (password == null) {
            return false;
        }
        int length = password.length();
        if (length < minLength || length > PASSWORD_MAX) {
            return false;
        }
        return !password.equals(loginName);
    }
}
