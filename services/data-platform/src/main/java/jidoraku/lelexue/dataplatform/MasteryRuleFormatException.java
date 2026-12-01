package jidoraku.lelexue.dataplatform;

/** 规则文件格式错误。消息说明出错的字段与原因，便于学科自行修正。 */
public final class MasteryRuleFormatException extends IllegalArgumentException {

    private static final long serialVersionUID = 1L;

    public MasteryRuleFormatException(String message) {
        super(message);
    }
}
