package jidoraku.lelexue.dataplatform;

/** 写入类接收端的结果与 HTTP 状态：200 成功（含重复）、400 格式错误（不重试）、401 令牌无效、403 身份不符、503 暂时失败（重试）。 */
public enum ReceiveResult {
    ACCEPTED(200, "accepted"), DUPLICATE(200, "duplicate"), REJECTED(400, "rejected"),
    UNAUTHORIZED(401, "unauthorized"), FORBIDDEN(403, "forbidden"), RETRY(503, "retry");

    public final int status;
    public final String label;

    ReceiveResult(int status, String label) {
        this.status = status;
        this.label = label;
    }
}
