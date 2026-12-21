package jidoraku.lelexue.dataplatform;

import static org.junit.jupiter.api.Assertions.*;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import java.util.stream.Stream;
import org.junit.jupiter.api.Test;

/** D-12e：化学题库中的知识点编码采用 0029 第 4 条格式的确认（只读，不改 apps/chemistry）。 */
class ChemistryKnowledgePointMappingTest {

    private static final Path DATA = Path.of("..", "..", "apps", "chemistry", "assets", "data");

    @Test
    void everyKnowledgePointIdInChemistryDataIsValidChemistryCode() throws IOException {
        org.junit.jupiter.api.Assumptions.assumeTrue(Files.isDirectory(DATA), "题库目录已不在该路径，跳过");
        ObjectMapper mapper = new ObjectMapper();
        Set<String> ids = new TreeSet<>();
        List<Path> files;
        try (Stream<Path> s = Files.list(DATA)) {
            files = s.filter(f -> f.toString().endsWith(".json")).toList();
        }
        for (Path p : files) {
            collect(mapper.readTree(Files.readString(p)), ids);
        }
        assertFalse(ids.isEmpty(), "化学数据中应至少有一个 knowledgePointId");
        for (String id : ids) {
            KnowledgePointId parsed = new KnowledgePointId(id);
            assertEquals("chemistry", parsed.subject(), id);
            assertTrue(id.startsWith("chemistry.g9.v1.u"), id);
        }
    }

    private static void collect(JsonNode node, Set<String> out) {
        if (node.isObject()) {
            node.fields().forEachRemaining(e -> {
                if (e.getKey().equals("knowledgePointId") && e.getValue().isTextual()) {
                    out.add(e.getValue().asText());
                } else {
                    collect(e.getValue(), out);
                }
            });
        } else if (node.isArray()) {
            node.forEach(n -> collect(n, out));
        }
    }
}
