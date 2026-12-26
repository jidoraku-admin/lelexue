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
 * S-74-f：库里只有 legal-review-checklist.md 第 1 节列的数据（儿童规定第 11、13 条）。
 * 扫描 identity 全部迁移，出现真实姓名、证件、手机号、地址、学校、人脸、位置、明文口令或明文令牌列即失败。
 * 这是代码侧核对；线上库实际列仍须真人抽查。
 */
class NoSensitiveColumnsTest {

    private static final Pattern FORBIDDEN = Pattern.compile(
            "(?i)\\b(real_name|full_name|id_card|id_number|phone|mobile|address|school|school_name|face"
                    + "|latitude|longitude|location|password|plain_password|passwd|token|raw_token)\\b");

    private static List<Path> migrations() throws IOException {
        try (Stream<Path> files = Files.walk(Path.of("src/main/resources/db/migration"))) {
            return files.filter(f -> f.toString().endsWith(".sql")).collect(Collectors.toList());
        }
    }

    @Test
    void migrationsHaveNoSensitiveColumns() throws IOException {
        List<String> offenders = new ArrayList<>();
        for (Path p : migrations()) {
            for (String line : Files.readAllLines(p)) {
                String code = line.contains("--") ? line.substring(0, line.indexOf("--")) : line;
                if (FORBIDDEN.matcher(code).find()) {
                    offenders.add(p.getFileName() + " " + code.trim());
                }
            }
        }
        assertTrue(offenders.isEmpty(), "迁移含敏感列：" + offenders);
    }

    @Test
    void scannerSeesTheMigrations() throws IOException {
        assertTrue(migrations().size() >= 10, "扫描到的迁移数：" + migrations().size());
    }
}
