package jidoraku.lelexue.identity;

/**
 * 短信验证码发送接口（0015 第二条）。
 *
 * <p>本地阶段只使用 {@link LocalLogSmsSender}，不接入任何收费的短信服务商。
 * 接入真实服务商须另附报价，由总监另行决定。
 */
public interface SmsSender {

    /**
     * 发送验证码。
     *
     * @param phone 手机号（非空）
     * @param code  验证码（非空）
     * @throws IllegalArgumentException 手机号或验证码为空
     */
    void sendVerificationCode(String phone, String code);
}
