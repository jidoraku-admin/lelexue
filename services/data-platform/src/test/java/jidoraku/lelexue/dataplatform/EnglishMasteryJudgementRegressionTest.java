package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Path;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * D-09b：用英语 10.1–10.3 规则文件（mastery-rules/english.json，D-23）与样例答题，
 * 回归 1★、2★ 判定（MasteryEvaluator，D-09a）。纯判定，不接数据库。
 * 英语 1★ 与 3★ 暂不发布（#7 裁定），规则文件只有 2★ 一条；本测试同时固定这一点。
 */
class EnglishMasteryJudgementRegressionTest {

    private static final Instant T0 = Instant.parse("2026-12-07T10:00:00Z");
    private List<MasteryRule> rules;

    @BeforeEach
    void load() throws Exception {
        rules = MasteryRuleLoader.load(Path.of("src/main/resources/mastery-rules/english.json"));
    }

    private static List<AnswerAttempt> seq(String type, boolean... correct) {
        List<AnswerAttempt> out = new ArrayList<>();
        for (int i = 0; i < correct.length; i++) {
            out.add(new AnswerAttempt("a" + i, correct[i], type, T0.plusSeconds(i)));
        }
        return out;
    }

    /** 对规则文件中的全部规则判定，返回满足的等级。 */
    private List<Integer> achievedLevels(List<AnswerAttempt> history) {
        return rules.stream().filter(r -> MasteryEvaluator.satisfied(r, history))
                .map(MasteryRule::level).collect(Collectors.toList());
    }

    @Test
    void oneStarHasNoRuleInEnglishFile() {
        assertTrue(rules.stream().noneMatch(r -> r.level() == 1));
        // 即使全对，也不会判出 1★
        assertFalse(achievedLevels(seq("use", true, true, true, true, true, true)).contains(1));
    }

    @Test
    void twoStarReachedAtFifthCorrectUseAnswer() {
        assertEquals(List.of(), achievedLevels(seq("use", true, true, true, true)));
        assertEquals(List.of(2), achievedLevels(seq("use", true, true, true, true, true)));
    }

    @Test
    void twoStarThresholdBoundary() {
        // 4/5 = 0.8 满足（含边界）；3/5 不满足
        assertEquals(List.of(2), achievedLevels(seq("use", true, true, true, true, false)));
        assertEquals(List.of(), achievedLevels(seq("use", true, true, true, false, false)));
    }

    @Test
    void twoStarWindowAllKeepsEarlyMistakes() {
        // window=all：前面的错题不会被滚动窗口挤掉。5/7 不满足，补到 8/10 才满足
        List<AnswerAttempt> h = new ArrayList<>(seq("use", false, false, true, true, true, true, true));
        assertEquals(List.of(), achievedLevels(h));
        h.addAll(seq("use", true, true, true));
        assertEquals(List.of(2), achievedLevels(h));
    }

    @Test
    void twoStarCountsOnlyUseItems() {
        List<AnswerAttempt> h = new ArrayList<>(seq("recognize", true, true, true, true, true, true, true, true));
        h.addAll(seq("use", true, true, true, true));
        assertEquals(List.of(), achievedLevels(h));
        h.addAll(seq("use", true));
        assertEquals(List.of(2), achievedLevels(h));
    }

    @Test
    void twoStarStaysSatisfiedWhenMoreCorrectAnswersFollow() {
        assertEquals(List.of(2), achievedLevels(seq("use", true, true, true, true, true, true, true, true)));
    }

    @Test
    void emptyHistoryAchievesNothing() {
        assertEquals(List.of(), achievedLevels(List.of()));
    }
}
