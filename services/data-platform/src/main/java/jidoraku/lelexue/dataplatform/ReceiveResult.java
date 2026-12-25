package jidoraku.lelexue.dataplatform;

/** 写入类接收端的结果与 HTTP 状态：200 成功（含重复）、400 格式错误（不重试）、401 令牌无效、403 身份不符、503 暂时失败（重试）。 */
public enum ReceiveResult {
    ACCEPTED(200, "accepted"), DUPLICATE(200, "duplicate"), REJECTED(400, "rejected"),
    UNAUTHORIZED(401, "unauthorized"), FORBIDDEN(403, "forbidden"),
    /** D-34：监护人已撤回 personal-info 同意，写入被拒绝；客户端应停止上传并清空队列，不要重试。 */
    CONSENT_WITHDRAWN(403, "consent_withdrawn"), RETRY(503, "retry");

    public final int status;
    public final String label;

    ReceiveResult(int status, String label) {
        this.status = status;
        this.label = label;
    }
}
