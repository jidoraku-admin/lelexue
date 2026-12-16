package jidoraku.lelexue.dataplatform;

import java.util.Optional;

/**
 * 会话核对（D-28）：把请求里的会话令牌换成它所属的 UserId；令牌无效、过期或已撤销返回空。
 * 实现与共通 S-48-a 对齐（沿用 identity 的 SessionService.validate）。接收端只信这里返回的 UserId，不信请求体。
 */
@FunctionalInterface
public interface SessionVerifier {

    Optional<String> userIdOf(String token);
}
