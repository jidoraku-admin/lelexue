package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.io.IOException;
import java.math.BigDecimal;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

class MasteryRuleLoaderTest {

    /** 默认合法规则；overrides 为成对的 字段名, JSON 原始值，同名字段覆盖默认值。 */
    private static String rule(String... overrides) {
        Map<String, String> fields = new LinkedHashMap<>();
        fields.put("level", "1");
        fields.put("metric", "\"accuracy\"");
        fields.put("threshold", "0.8");
        fields.put("minCount", "5");
        fields.put("window", "\"all\"");
        for (int i = 0; i < overrides.length; i += 2) {
            if (overrides[i + 1] == null) {
                fields.remove(overrides[i]);
            } else {
                fields.put(overrides[i], overrides[i + 1]);
            }
        }
        StringBuilder sb = new StringBuilder("{");
        fields.forEach((k, v) -> {
            if (sb.length() > 1) {
                sb.append(", ");
            }
            sb.append('"').append(k).append("\": ").append(v);
        });
        return sb.append('}').toString();
    }

    private static String file(String subject, String... rules) {
        return "{\"subject\": \"" + subject + "\", \"rules\": [" + String.join(", ", rules) + "]}";
    }

    private static void assertRejected(String json, String expectedFragment) {
        MasteryRuleFormatException e = assertThrows(MasteryRuleFormatException.class,
                () -> MasteryRuleLoader.parse(json, null));
        assertTrue(e.getMessage().contains(expectedFragment),
                "消息应包含 [" + expectedFragment + "]，实际: " + e.getMessage());
    }

    @Test
    void loadsValidRulesAndKeepsExactThreshold() {
        List<MasteryRule> rules = MasteryRuleLoader.parse(
                file("english", rule(), rule("level", "2", "threshold", "0.9", "window", "\"attempt\"")),
                "english");

        assertEquals(2, rules.size());
        MasteryRule first = rules.get(0);
        assertEquals("english", first.subject());
        assertEquals(1, first.level());
        assertNull(first.itemType());
        assertEquals(0, new BigDecimal("0.8").compareTo(first.threshold()));
        assertEquals(5, first.minCount());
        assertEquals(WindowKind.ALL, first.window());

        MasteryRule second = rules.get(1);
        assertEquals(2, second.level());
        assertEquals(0, new BigDecimal("0.9").compareTo(second.threshold()));
        assertEquals(WindowKind.ATTEMPT, second.window());
    }

    @Test
    void acceptsItemTypeAsStringOrNull() {
        List<MasteryRule> withType = MasteryRuleLoader.parse(
                file("english", rule("itemType", "\"application\"")), "english");
        assertEquals("application", withType.get(0).itemType());

        List<MasteryRule> nullType = MasteryRuleLoader.parse(
                file("english", rule("itemType", "null")), "english");
        assertNull(nullType.get(0).itemType());
    }

    @Test
    void thresholdBoundariesZeroAndOneAreAccepted() {
        assertDoesNotThrow(() -> MasteryRuleLoader.parse(file("math", rule("threshold", "0")), "math"));
        assertDoesNotThrow(() -> MasteryRuleLoader.parse(file("math", rule("threshold", "1")), "math"));
    }

    @Test
    void rejectsThresholdOutOfRange() {
        assertRejected(file("english", rule("threshold", "1.2")), "threshold 须在 0–1 之间");
        assertRejected(file("english", rule("threshold", "-0.1")), "threshold 须在 0–1 之间");
    }

    @Test
    void rejectsThresholdAsString() {
        assertRejected(file("english", rule("threshold", "\"0.8\"")), "threshold 必须是数字");
    }

    @Test
    void rejectsMinCountBelowOneOrNonInteger() {
        assertRejected(file("english", rule("minCount", "0")), "minCount 须大于 0");
        assertRejected(file("english", rule("minCount", "5.5")), "minCount 必须是整数");
        assertRejected(file("english", rule("minCount", "\"5\"")), "minCount 必须是整数");
    }

    @Test
    void rejectsInvalidWindow() {
        assertRejected(file("english", rule("window", "\"rolling\"")), "window 只能是 attempt 或 all");
        assertRejected(file("english", rule("window", "\"ALL\"")), "window 只能是 attempt 或 all");
    }

    @Test
    void rejectsMissingRequiredRuleField() {
        String withoutMinCount = "{\"level\": 1, \"metric\": \"accuracy\", \"threshold\": 0.8, \"window\": \"all\"}";
        assertRejected(file("english", withoutMinCount), "缺少字段 minCount");
        String withoutWindow = "{\"level\": 1, \"metric\": \"accuracy\", \"threshold\": 0.8, \"minCount\": 5}";
        assertRejected(file("english", withoutWindow), "缺少字段 window");
    }

    @Test
    void rejectsUnknownFieldsAtEveryLevel() {
        assertRejected(file("english", rule("difficulty", "2")), "含未知字段 difficulty");
        assertRejected("{\"subject\": \"english\", \"rules\": [" + rule() + "], \"extra\": 1}",
                "含未知字段 extra");
    }

    @Test
    void rejectsInvalidLevels() {
        assertRejected(file("english", rule("level", "4")), "只能是 1、2 或 3");
        assertRejected(file("english", rule("level", "0")), "只能是 1、2 或 3");
        assertRejected(file("english", rule("level", "\"1\"")), "必须是整数 1、2 或 3");
    }

    @Test
    void rejectsLevelThreeWithAccuracy() {
        assertRejected(file("english", rule("level", "3")), "只能配 metric=spaced_review_pass");
    }

    @Test
    void rejectsUnknownMetric() {
        assertRejected(file("english", rule("metric", "\"bogus\"")), "只能是 accuracy 或 spaced_review_pass");
    }

    @Test
    void acceptsSpacedReviewPassAtLevelThreeWithoutThreshold() {
        List<MasteryRule> rules = MasteryRuleLoader.parse(file("english",
                rule(),
                rule("level", "3", "metric", "\"spaced_review_pass\"", "threshold", null,
                        "minCount", "2", "window", "\"all\"", "reviewGapDays", "7")), "english");
        MasteryRule three = rules.get(1);
        assertEquals(3, three.level());
        assertEquals(MasteryRule.Metric.SPACED_REVIEW_PASS, three.metric());
        assertNull(three.threshold());
        assertEquals(2, three.minCount());
        assertEquals(WindowKind.ALL, three.window());
        assertEquals(7, three.reviewGapDays());
    }

    @Test
    void acceptsAccuracyRuleWithoutReviewGapDaysAndExposesNull() {
        MasteryRule accuracy = MasteryRuleLoader.parse(file("english", rule()), "english").get(0);
        assertEquals(MasteryRule.Metric.ACCURACY, accuracy.metric());
        assertNull(accuracy.reviewGapDays());
    }

    @Test
    void rejectsSpacedReviewPassWithThreshold() {
        assertRejected(file("english", rule("level", "3", "metric", "\"spaced_review_pass\"",
                "window", "\"all\"", "reviewGapDays", "7")), "threshold 在 metric=spaced_review_pass 时必须省略");
    }

    @Test
    void rejectsSpacedReviewPassWithoutOrInvalidReviewGapDays() {
        assertRejected(file("english", rule("level", "3", "metric", "\"spaced_review_pass\"",
                "threshold", null, "window", "\"all\"")), "缺少字段 reviewGapDays");
        assertRejected(file("english", rule("level", "3", "metric", "\"spaced_review_pass\"",
                "threshold", null, "window", "\"all\"", "reviewGapDays", "0")), "reviewGapDays 须 ≥ 1");
        assertRejected(file("english", rule("level", "3", "metric", "\"spaced_review_pass\"",
                "threshold", null, "window", "\"all\"", "reviewGapDays", "\"7\"")), "reviewGapDays 必须是整数");
    }

    @Test
    void rejectsSpacedReviewPassWithAttemptWindow() {
        assertRejected(file("english", rule("level", "3", "metric", "\"spaced_review_pass\"",
                "threshold", null, "window", "\"attempt\"", "reviewGapDays", "7")), "只能为 all");
    }

    @Test
    void rejectsReviewGapDaysForAccuracy() {
        assertRejected(file("english", rule("reviewGapDays", "7")), "reviewGapDays 仅用于 metric=spaced_review_pass");
    }

    @Test
    void rejectsDuplicateLevel() {
        assertRejected(file("english", rule(), rule("threshold", "0.9")), "level=1 与 rules[0] 重复");
    }

    @Test
    void rejectsEmptyOrMissingRules() {
        assertRejected("{\"subject\": \"english\", \"rules\": []}", "rules 不能为空");
        assertRejected("{\"subject\": \"english\"}", "缺少字段 rules");
        assertRejected("{\"subject\": \"english\", \"rules\": {}}", "rules 必须是数组");
    }

    @Test
    void rejectsEmptyItemType() {
        assertRejected(file("english", rule("itemType", "\"  \"")), "itemType 不能为空字符串");
    }

    @Test
    void rejectsBadSubjectCodeAndMismatch() {
        assertRejected("{\"subject\": \"English\", \"rules\": [" + rule() + "]}", "须为小写英文字母");
        assertRejected("{\"rules\": [" + rule() + "]}", "缺少字段 subject");
        assertThrows(MasteryRuleFormatException.class,
                () -> MasteryRuleLoader.parse(file("math", rule()), "english"));
    }

    @Test
    void rejectsInvalidJsonWithoutEchoingContent() {
        MasteryRuleFormatException e = assertThrows(MasteryRuleFormatException.class,
                () -> MasteryRuleLoader.parse("{\"subject\": \"english\", \"rules\": [", null));
        assertTrue(e.getMessage().startsWith("不是合法的 JSON"));
        assertFalse(e.getMessage().contains("english"));
    }

    @Test
    void rejectsNonObjectRoot() {
        assertRejected("[1, 2]", "根节点必须是对象");
    }

    @Test
    void loadsFromFileWithSubjectTakenFromFileName(@TempDir Path dir) throws IOException {
        Path good = dir.resolve("english.json");
        Files.writeString(good, file("english", rule()));
        List<MasteryRule> rules = MasteryRuleLoader.load(good);
        assertEquals("english", rules.get(0).subject());
    }

    @Test
    void rejectsFileWhoseContentSubjectDiffersFromFileName(@TempDir Path dir) throws IOException {
        Path wrong = dir.resolve("math.json");
        Files.writeString(wrong, file("english", rule()));
        MasteryRuleFormatException e = assertThrows(MasteryRuleFormatException.class,
                () -> MasteryRuleLoader.load(wrong));
        assertTrue(e.getMessage().contains("subject 与文件名不一致"));
    }

    @Test
    void rejectsNonJsonFileExtension(@TempDir Path dir) throws IOException {
        Path txt = dir.resolve("english.txt");
        Files.writeString(txt, file("english", rule()));
        assertThrows(MasteryRuleFormatException.class, () -> MasteryRuleLoader.load(txt));
    }

    @Test
    void failedLoadReturnsNoPartialResult() {
        // 第二条非法：整体拒绝，不返回第一条
        String json = file("english", rule(), rule("threshold", "2"));
        assertThrows(MasteryRuleFormatException.class, () -> MasteryRuleLoader.parse(json, "english"));
    }
}
