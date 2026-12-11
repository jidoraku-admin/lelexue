package jidoraku.lelexue.aigateway;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * 学生数据三道判定（第 4 节）。返回命中的字段名；空列表表示未命中。
 * 文本模式命中记为伪字段名 "text:phone" 等，不含值。
 */
public class StudentDataDetector {
    private final List<String> exact;
    private final List<String> prefixes;

    private static final Pattern PHONE = Pattern.compile("(?<!\\d)1[3-9]\\d{9}(?!\\d)");
    private static final Pattern EMAIL = Pattern.compile("[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+");
    private static final Pattern ID_CARD = Pattern.compile("(?<!\\d)\\d{17}[\\dXx](?!\\d)");
    private static final Pattern LONG_DIGITS = Pattern.compile("\\d{18,}");

    /** 禁止字段名清单可配置；以 * 结尾为前缀匹配。 */
    public StudentDataDetector(List<String> forbiddenNames) {
        List<String> e = new ArrayList<>();
        List<String> p = new ArrayList<>();
        for (String n : forbiddenNames) {
            String k = n.toLowerCase(Locale.ROOT);
            if (k.endsWith("*")) {
                p.add(k.substring(0, k.length() - 1));
            } else {
                e.add(k);
            }
        }
        this.exact = List.copyOf(e);
        this.prefixes = List.copyOf(p);
    }

    public static StudentDataDetector withDefaults() {
        return new StudentDataDetector(List.of(
            "userId", "studentName", "realName", "school", "class", "grade", "phone", "email",
            "address", "guardian*", "parent*", "answer", "answers", "attempt*", "score",
            "progress", "mistake*", "deviceId"));
    }

    public List<String> detect(GatewayRequest r) {
        Set<String> hits = new LinkedHashSet<>();
        if (r.userId() != null) {
            hits.add("userId");
        }
        for (String n : r.fieldNames()) {
            scanName(n, hits);
        }
        for (String n : r.variables().keySet()) {
            scanName(n, hits);
        }
        if (r.purpose().studentRelated()) {
            hits.add("purpose:" + r.purpose().name().toLowerCase(Locale.ROOT));
        }
        List<String> texts = new ArrayList<>(r.texts());
        texts.addAll(r.variables().values());
        for (String t : texts) {
            if (t == null) {
                continue;
            }
            if (PHONE.matcher(t).find()) {
                hits.add("text:phone");
            }
            if (EMAIL.matcher(t).find()) {
                hits.add("text:email");
            }
            if (ID_CARD.matcher(t).find()) {
                hits.add("text:idcard");
            }
            if (LONG_DIGITS.matcher(t).find()) {
                hits.add("text:longdigits");
            }
        }
        return List.copyOf(hits);
    }

    private void scanName(String name, Set<String> hits) {
        if (name == null) {
            return;
        }
        String k = name.toLowerCase(Locale.ROOT);
        if (exact.contains(k)) {
            hits.add(name);
            return;
        }
        for (String p : prefixes) {
            if (k.startsWith(p)) {
                hits.add(name);
                return;
            }
        }
    }
}
