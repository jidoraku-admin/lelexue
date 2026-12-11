package jidoraku.lelexue.aigateway;

/** 用途白名单（ai-gateway.md 第 3 节）。 */
public enum Purpose {
    ITEM_GEN(true, false),
    ASSET_TEXT(true, false),
    EMBED_CONTENT(true, false),
    HINT(false, true),
    EXPLAIN(false, true),
    FEEDBACK_SUMMARY(false, true);

    private final boolean cloudAllowed;
    private final boolean studentRelated;

    Purpose(boolean cloudAllowed, boolean studentRelated) {
        this.cloudAllowed = cloudAllowed;
        this.studentRelated = studentRelated;
    }

    public boolean cloudAllowed() { return cloudAllowed; }

    /** hint、explain、feedback_summary 一律视为学生相关（第 4 节第 2 道）。 */
    public boolean studentRelated() { return studentRelated; }
}
