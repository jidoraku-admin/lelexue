package jidoraku.lelexue.identity;

import java.util.List;

/** 未成年人模式状态（identity.md §10.2）。minor=false 时 restrictions 为空。 */
public record MinorState(String userId, boolean minor, String source, List<String> restrictions) {

    /** 0030 第 10 条的限制项（§10.3）。 */
    public static final List<String> MINOR_RESTRICTIONS =
            List.of("no_social", "no_purchase", "push_night_quiet", "playtime_limit");
}
