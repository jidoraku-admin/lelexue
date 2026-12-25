package jidoraku.lelexue.dataplatform;

import java.util.Map;

/** 启动配置：全部来自环境变量（0077 第 4 条），不含任何默认密钥或地址。 */
public record DataPlatformConfig(
        String dbUrl,
        String dbUser,
        String dbPassword,
        String identityDbUrl,
        String bindHost,
        int port,
        boolean referralEnabled,
        String opsToken) {

    public static DataPlatformConfig fromEnv(Map<String, String> env) {
        String portText = opt(env, "DATA_PLATFORM_PORT", "8082");
        int port;
        try {
            port = Integer.parseInt(portText);
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("invalid config: DATA_PLATFORM_PORT=" + portText);
        }
        if (port < 0 || port > 65535) {
            throw new IllegalArgumentException("invalid config: DATA_PLATFORM_PORT=" + portText);
        }
        return new DataPlatformConfig(
                req(env, "DATA_PLATFORM_DB_URL"),
                req(env, "DATA_PLATFORM_DB_USER"),
                req(env, "DATA_PLATFORM_DB_PASSWORD"),
                opt(env, "DATA_PLATFORM_IDENTITY_DB_URL", ""),
                opt(env, "DATA_PLATFORM_BIND_HOST", "127.0.0.1"),
                port,
                Boolean.parseBoolean(opt(env, "DATA_PLATFORM_REFERRAL_ENABLED", "false")),
                opt(env, "DATA_PLATFORM_OPS_TOKEN", ""));
    }

    private static String opt(Map<String, String> env, String k, String d) {
        String v = env.get(k);
        return (v == null || v.isBlank()) ? d : v.trim();
    }

    private static String req(Map<String, String> env, String k) {
        String v = env.get(k);
        if (v == null || v.isBlank()) {
            throw new IllegalArgumentException("missing config: " + k);
        }
        return v.trim();
    }

    @Override
    public String toString() {
        return "DataPlatformConfig[bind=" + bindHost + ":" + port + ", referral=" + referralEnabled
                + ", opsDelete=" + (opsToken.isEmpty() ? "off" : "on") + ", identityDb=" + (identityDbUrl.isEmpty() ? "off" : "on") + "]";
    }
}
