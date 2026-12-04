package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashSet;
import java.util.Set;
import org.junit.jupiter.api.Test;

/** D-12b：数学第一单元知识点编码映射（MA-25-a）采用 0029 第 4 条格式的确认。 */
class MathKnowledgePointMappingTest {

    private static final Path MAPPING = Path.of("..", "..", "docs", "data", "math-g3-unit01-knowledge-points.json");

    @Test
    void everyIdIsValidUniqueAndMatchesFileScope() throws IOException {
        JsonNode root = new ObjectMapper().readTree(Files.readString(MAPPING));
        String subject = root.get("subject").asText();
        int grade = root.get("grade").asInt();
        int volume = root.get("volume").asInt();
        Set<String> seen = new HashSet<>();
        for (JsonNode unit : root.get("units")) {
            for (JsonNode kp : unit) {
                String id = kp.get("id").asText();
                KnowledgePointId parsed = new KnowledgePointId(id);
                assertEquals(subject, parsed.subject(), id);
                assertTrue(id.startsWith(subject + ".g" + grade + ".v" + volume + ".u01.k"), id);
                assertTrue(seen.add(id), "重复编码: " + id);
            }
        }
        assertEquals(6, seen.size(), "第一单元应为 k001–k006");
    }
}
