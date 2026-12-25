package jidoraku.lelexue.identity;

import org.junit.jupiter.api.Test;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * S-74-f：日志不含口令（儿童规定第 13 条）。扫描 identity 主代码中的日志与标准输出语句，
 * 任何一条里出现口令、哈希、令牌字样即失败。验证码桩（LocalLogSmsSender）不属于口令，
 * 且只用于本地与内部预览。
 */
class NoSecretsInLogsTest {

    private static final Pattern LOG_CALL = Pattern.compile(
            "(LOG|log|logger)\\.(trace|debug|info|warn|error)\\(|System\\.(out|err)\\.|printStackTrace");
    private static final Pattern SECRET = Pattern.compile(
            "(?i)password|passwd|口令|hash|token|secret");

    private static List<Path> sources() throws IOException {
        try (Stream<Path> files = Files.walk(Path.of("src/main/java"))) {
            return files.filter(f -> f.toString().endsWith(".java")).collect(Collectors.toList());
        }
    }

    @Test
    void logStatementsNeverMentionSecrets() throws IOException {
        List<String> offenders = new ArrayList<>();
        for (Path p : sources()) {
            List<String> lines = Files.readAllLines(p);
            for (int i = 0; i < lines.size(); i++) {
                String line = lines.get(i);
                if (LOG_CALL.matcher(line).find() && SECRET.matcher(line).find()) {
                    offenders.add(p + ":" + (i + 1) + " " + line.trim());
                }
            }
        }
        assertTrue(offenders.isEmpty(), "日志语句含口令/令牌字样：" + offenders);
    }

    @Test
    void scannerSeesTheKnownLogStatements() throws IOException {
        // 防止扫描路径失效而空过：已知至少有两处日志语句。
        long count = 0;
        for (Path p : sources()) {
            for (String l : Files.readAllLines(p)) {
                if (LOG_CALL.matcher(l).find()) {
                    count++;
                }
            }
        }
        assertTrue(count >= 2, "扫描到的日志语句数：" + count);
    }
}
