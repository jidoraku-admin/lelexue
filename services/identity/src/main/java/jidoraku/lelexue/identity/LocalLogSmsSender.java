package jidoraku.lelexue.identity;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

/**
 * 本地短信桩：不发送真实短信，只把验证码写入本地日志（0015 第二条 b）。
 *
 * <p>手机号在日志中只保留后四位。本实现只用于本地开发与内部预览，不得在对外环境使用。
 */
@Component
public class LocalLogSmsSender implements SmsSender {

    private static final Logger LOG = LoggerFactory.getLogger(LocalLogSmsSender.class);

    @Override
    public void sendVerificationCode(String phone, String code) {
        if (phone == null || phone.isBlank()) {
            throw new IllegalArgumentException("phone must not be blank");
        }
        if (code == null || code.isBlank()) {
            throw new IllegalArgumentException("code must not be blank");
        }
        String tail = phone.length() <= 4 ? phone : phone.substring(phone.length() - 4);
        LOG.info("[LOCAL-SMS] to=***{} code={}", tail, code);
    }
}
