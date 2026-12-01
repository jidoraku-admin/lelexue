package jidoraku.lelexue.dataplatform;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.json.JsonMapper;
import java.io.IOException;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeMap;
import java.util.regex.Pattern;

/**
 * 掌握等级规则文件加载器（#92 F1）。
 *
 * <p>文件位置：{@code mastery-rules/<subject>.json}，由各学科以 PR 维护数值；数据平台只校验格式。
 * 格式（共通 v1，gamification §9）：
 * <pre>
 * {
 *   "subject": "english",
 *   "rules": [
 *     {"level": 1, "itemType": null, "metric": "accuracy", "threshold": 0.8, "minCount": 5, "window": "all"}
 *   ]
 * }
 * </pre>
 *
 * <p>指标与字段组合（gamification §9 / §9.1）：
 * <ul>
 *   <li>{@code accuracy}：level 1 或 2；必填 threshold（0–1）；不得有 reviewGapDays。</li>
 *   <li>{@code spaced_review_pass}：level 1–3（3★ 只能用此指标）；threshold 必须省略或 null；
 *       必填 reviewGapDays（≥1）；window 只能为 all。</li>
 * </ul>
 *
 * <p>校验规则：未知字段、缺失字段、类型不符、阈值越界、minCount 小于 1、window 取值非法、
 * 指标与字段组合不符、同一 level 重复、subject 与期望值不符，一律拒绝加载，
 * 并抛出 {@link MasteryRuleFormatException}。加载失败不会产生部分结果。
 */
public final class MasteryRuleLoader {

    /** 学科代码：小写英文字母，与共通 SubjectCode 一致。 */
    private static final Pattern SUBJECT_CODE = Pattern.compile("[a-z]+");

    private static final Set<String> ROOT_FIELDS = Set.of("subject", "rules");
    private static final Set<String> RULE_REQUIRED = Set.of("level", "metric", "minCount", "window");
    private static final Set<String> RULE_FIELDS = Set.of(
            "level", "itemType", "metric", "threshold", "minCount", "window", "reviewGapDays");

    private static final String METRIC_ACCURACY = "accuracy";
    private static final String METRIC_SPACED = "spaced_review_pass";
    private static final Set<String> WINDOW_VALUES = Set.of("attempt", "all");

    /** 保留 threshold 的精确小数，避免 0.8 变成二进制浮点近似值。 */
    private static final ObjectMapper MAPPER = JsonMapper.builder()
            .enable(DeserializationFeature.USE_BIG_DECIMAL_FOR_FLOATS)
            .build();

    private MasteryRuleLoader() {
    }

    /**
     * 从文件加载。学科代码取自文件名（{@code <subject>.json}），文件内 subject 必须与之一致。
     */
    public static List<MasteryRule> load(Path file) throws IOException {
        Objects.requireNonNull(file, "file");
        String fileName = file.getFileName().toString();
        if (!fileName.endsWith(".json")) {
            throw new MasteryRuleFormatException("规则文件须为 .json 后缀: " + fileName);
        }
        String expectedSubject = fileName.substring(0, fileName.length() - ".json".length());
        String json = Files.readString(file, StandardCharsets.UTF_8);
        return parse(json, expectedSubject);
    }

    /**
     * 解析规则 JSON 文本。
     *
     * @param expectedSubject 期望的学科代码；为 null 时只检查格式，不核对学科。
     */
    public static List<MasteryRule> parse(String json, String expectedSubject) {
        Objects.requireNonNull(json, "json");
        JsonNode root = readTree(json);
        if (!root.isObject()) {
            throw new MasteryRuleFormatException("根节点必须是对象");
        }
        rejectUnknownFields(root, ROOT_FIELDS, "根节点");

        String subject = requireText(root, "subject", "根节点");
        if (!SUBJECT_CODE.matcher(subject).matches()) {
            throw new MasteryRuleFormatException("subject 须为小写英文字母: " + subject);
        }
        if (expectedSubject != null && !expectedSubject.equals(subject)) {
            throw new MasteryRuleFormatException(
                    "subject 与文件名不一致: 文件期望 " + expectedSubject + "，内容为 " + subject);
        }

        JsonNode rulesNode = root.get("rules");
        if (rulesNode == null) {
            throw new MasteryRuleFormatException("缺少字段 rules");
        }
        if (!rulesNode.isArray()) {
            throw new MasteryRuleFormatException("rules 必须是数组");
        }
        if (rulesNode.isEmpty()) {
            throw new MasteryRuleFormatException("rules 不能为空");
        }

        Map<Integer, Integer> seenLevels = new TreeMap<>();
        List<MasteryRule> rules = new ArrayList<>(rulesNode.size());
        int index = 0;
        for (JsonNode ruleNode : rulesNode) {
            String where = "rules[" + index + "]";
            MasteryRule rule = parseRule(ruleNode, subject, where);
            Integer previous = seenLevels.putIfAbsent(rule.level(), index);
            if (previous != null) {
                throw new MasteryRuleFormatException(where + " 的 level=" + rule.level()
                        + " 与 rules[" + previous + "] 重复；同一学科每个 level 只能有一条规则");
            }
            rules.add(rule);
            index++;
        }
        return List.copyOf(rules);
    }

    private static MasteryRule parseRule(JsonNode node, String subject, String where) {
        if (!node.isObject()) {
            throw new MasteryRuleFormatException(where + " 必须是对象");
        }
        rejectUnknownFields(node, RULE_FIELDS, where);
        for (String field : RULE_REQUIRED) {
            if (!node.has(field)) {
                throw new MasteryRuleFormatException(where + " 缺少字段 " + field);
            }
        }

        int level = requireLevel(node.get("level"), where + ".level");

        String metric = requireText(node, "metric", where);
        if (!METRIC_ACCURACY.equals(metric) && !METRIC_SPACED.equals(metric)) {
            throw new MasteryRuleFormatException(where + ".metric 只能是 accuracy 或 spaced_review_pass，收到: " + metric);
        }
        boolean spaced = METRIC_SPACED.equals(metric);
        if (level == 3 && !spaced) {
            throw new MasteryRuleFormatException(where + ".level = 3 只能配 metric=spaced_review_pass（3★ 由间隔复习判定）");
        }

        BigDecimal threshold = null;
        JsonNode thresholdNode = node.get("threshold");
        if (spaced) {
            if (thresholdNode != null && !thresholdNode.isNull()) {
                throw new MasteryRuleFormatException(where + ".threshold 在 metric=spaced_review_pass 时必须省略或为 null");
            }
        } else {
            if (thresholdNode == null) {
                throw new MasteryRuleFormatException(where + " 缺少字段 threshold");
            }
            if (!thresholdNode.isNumber()) {
                throw new MasteryRuleFormatException(where + ".threshold 必须是数字（不能是字符串）");
            }
            threshold = thresholdNode.decimalValue();
            if (threshold.signum() < 0 || threshold.compareTo(BigDecimal.ONE) > 0) {
                throw new MasteryRuleFormatException(where + ".threshold 须在 0–1 之间，收到: " + threshold);
            }
        }

        Integer reviewGapDays = null;
        JsonNode gapNode = node.get("reviewGapDays");
        boolean hasGap = gapNode != null && !gapNode.isNull();
        if (spaced) {
            if (!hasGap) {
                throw new MasteryRuleFormatException(where + " 缺少字段 reviewGapDays（metric=spaced_review_pass 必填）");
            }
            if (!gapNode.isIntegralNumber() || !gapNode.canConvertToInt()) {
                throw new MasteryRuleFormatException(where + ".reviewGapDays 必须是整数");
            }
            reviewGapDays = gapNode.intValue();
            if (reviewGapDays < 1) {
                throw new MasteryRuleFormatException(where + ".reviewGapDays 须 ≥ 1，收到: " + reviewGapDays);
            }
        } else if (hasGap) {
            throw new MasteryRuleFormatException(where + ".reviewGapDays 仅用于 metric=spaced_review_pass");
        }

        JsonNode minCountNode = node.get("minCount");
        if (minCountNode == null || !minCountNode.isIntegralNumber() || !minCountNode.canConvertToInt()) {
            throw new MasteryRuleFormatException(where + ".minCount 必须是整数");
        }
        int minCount = minCountNode.intValue();
        if (minCount < 1) {
            throw new MasteryRuleFormatException(where + ".minCount 须大于 0，收到: " + minCount);
        }

        String window = requireText(node, "window", where);
        if (!WINDOW_VALUES.contains(window)) {
            throw new MasteryRuleFormatException(where + ".window 只能是 attempt 或 all，收到: " + window);
        }

        String itemType = null;
        if (node.has("itemType") && !node.get("itemType").isNull()) {
            itemType = requireText(node, "itemType", where);
            if (itemType.isBlank()) {
                throw new MasteryRuleFormatException(where + ".itemType 不能为空字符串；无题型过滤请写 null 或省略");
            }
        }

        if (spaced && !"all".equals(window)) {
            throw new MasteryRuleFormatException(where + ".window 在 metric=spaced_review_pass 时只能为 all（间隔判断依赖完整作答历史）");
        }

        try {
            WindowKind windowKind = WindowKind.valueOf(window.toUpperCase(Locale.ROOT));
            return spaced
                    ? new MasteryRule(subject, level, itemType, MasteryRule.Metric.SPACED_REVIEW_PASS,
                            null, minCount, windowKind, reviewGapDays)
                    : new MasteryRule(subject, level, itemType, MasteryRule.Metric.ACCURACY,
                            threshold, minCount, windowKind, null);
        } catch (IllegalArgumentException e) {
            throw new MasteryRuleFormatException(where + ": " + e.getMessage());
        }
    }

    private static int requireLevel(JsonNode node, String where) {
        if (node == null || !node.isIntegralNumber() || !node.canConvertToInt()) {
            throw new MasteryRuleFormatException(where + " 必须是整数 1、2 或 3");
        }
        int level = node.intValue();
        if (level < 1 || level > 3) {
            throw new MasteryRuleFormatException(where + " 只能是 1、2 或 3，收到: " + level);
        }
        return level;
    }

    private static String requireText(JsonNode parent, String field, String where) {
        JsonNode node = parent.get(field);
        if (node == null) {
            throw new MasteryRuleFormatException(where + " 缺少字段 " + field);
        }
        if (!node.isTextual()) {
            throw new MasteryRuleFormatException(where + "." + field + " 必须是字符串");
        }
        return node.asText();
    }

    private static void rejectUnknownFields(JsonNode node, Set<String> allowed, String where) {
        Iterator<String> names = node.fieldNames();
        while (names.hasNext()) {
            String name = names.next();
            if (!allowed.contains(name)) {
                throw new MasteryRuleFormatException(where + " 含未知字段 " + name);
            }
        }
    }

    private static JsonNode readTree(String json) {
        try {
            return MAPPER.readTree(json);
        } catch (JsonProcessingException e) {
            // 不回显原始内容，只给出位置信息
            var location = e.getLocation();
            String position = location == null ? "" : " (行 " + location.getLineNr() + ", 列 " + location.getColumnNr() + ")";
            throw new MasteryRuleFormatException("不是合法的 JSON" + position);
        }
    }
}
