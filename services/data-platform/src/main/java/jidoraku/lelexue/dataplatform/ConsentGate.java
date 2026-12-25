package jidoraku.lelexue.dataplatform;

/**
 * 撤回同意即生效（D-34，与共通 S-74-d 配合）：判断某学生是否已撤回 personal-info 同意。
 * 已撤回时，答题（掌握度事件、进度同步）与埋点写入一律拒绝，返回 {@link ReceiveResult#CONSENT_WITHDRAWN}。
 * 数据库异常向上抛出，接收端按 503 让客户端重试（不放行）。
 */
@FunctionalInterface
public interface ConsentGate {

    /** 不做同意检查（未装配身份库时的缺省，与既有行为一致）。 */
    ConsentGate ALLOW_ALL = studentId -> false;

    boolean isPersonalInfoWithdrawn(String studentId);
}
