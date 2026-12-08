package jidoraku.lelexue.identity;

/** 账号类型。 */
public enum AccountKind {
    PARENT,
    CLASS_OR_INSTITUTION,
    STUDENT,
    /** 运营后台角色（§9.8），只能经 registerOperator 建立。 */
    OPERATOR
}
