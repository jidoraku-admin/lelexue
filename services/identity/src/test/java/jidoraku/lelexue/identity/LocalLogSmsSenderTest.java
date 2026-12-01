package jidoraku.lelexue.identity;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

class LocalLogSmsSenderTest {

    private final SmsSender sender = new LocalLogSmsSender();

    @Test
    void acceptsPhoneAndCode() {
        assertDoesNotThrow(() -> sender.sendVerificationCode("13800138000", "123456"));
    }

    @Test
    void acceptsShortPhoneWithoutFailing() {
        assertDoesNotThrow(() -> sender.sendVerificationCode("12", "000000"));
    }

    @Test
    void rejectsBlankPhone() {
        assertThrows(IllegalArgumentException.class, () -> sender.sendVerificationCode(" ", "123456"));
        assertThrows(IllegalArgumentException.class, () -> sender.sendVerificationCode(null, "123456"));
    }

    @Test
    void rejectsBlankCode() {
        assertThrows(IllegalArgumentException.class, () -> sender.sendVerificationCode("13800138000", ""));
    }
}
