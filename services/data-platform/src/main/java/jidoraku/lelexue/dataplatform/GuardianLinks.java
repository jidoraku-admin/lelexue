package jidoraku.lelexue.dataplatform;

/** 家长与学生的关联核对（identity Link，D-30）：parentId 是否为 studentId 账号的家长。数据库异常向上抛出，由调用方按 503 处理。 */
@FunctionalInterface
public interface GuardianLinks {

    boolean isGuardianOf(String parentId, String studentId);
}
