package jidoraku.lelexue.aigateway;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;

/**
 * 通用 OpenAI 兼容适配器（决定 0076 修订）：POST {base}/chat/completions 与 {base}/embeddings。
 * Cloudflare Workers AI 兼容端点、私有库底层 Ollama、其他服务共用，换提供方只改配置。
 * 网关已先于本类做学生数据判定；异常消息不含密钥与请求内容。
 */
public final class OpenAiCompatBackend implements ModelBackend {
    private static final ObjectMapper JSON = new ObjectMapper();

    private final OpenAiCompatConfig config;
    private final HttpClient http;

    public OpenAiCompatBackend(OpenAiCompatConfig config) {
        this(config, HttpClient.newBuilder().connectTimeout(Duration.ofMillis(config.timeoutMs())).build());
    }

    OpenAiCompatBackend(OpenAiCompatConfig config, HttpClient http) {
        this.config = config;
        this.http = http;
    }

    @Override
    public String complete(GatewayRequest request) throws BackendUnavailableException {
        if (request.texts().isEmpty()) {
            throw new BackendUnavailableException("empty prompt");
        }
        ObjectNode body = JSON.createObjectNode();
        body.put("model", config.textModel());
        ArrayNode messages = body.putArray("messages");
        request.texts().forEach(t -> messages.addObject().put("role", "user").put("content", t));
        JsonNode content = call("/chat/completions", body).path("choices").path(0).path("message").path("content");
        if (!content.isTextual()) {
            throw new BackendUnavailableException("compat response missing");
        }
        return content.asText();
    }

    @Override
    public List<List<Double>> embed(GatewayRequest request) throws BackendUnavailableException {
        if (request.texts().isEmpty()) {
            throw new BackendUnavailableException("empty input");
        }
        if (config.embedModel() == null || config.embedModel().isBlank()) {
            throw new BackendUnavailableException("embed model not configured");
        }
        ObjectNode body = JSON.createObjectNode();
        body.put("model", config.embedModel());
        ArrayNode input = body.putArray("input");
        request.texts().forEach(input::add);
        JsonNode data = call("/embeddings", body).path("data");
        if (!data.isArray() || data.size() != request.texts().size()) {
            throw new BackendUnavailableException("compat embed response invalid");
        }
        List<List<Double>> out = new ArrayList<>();
        for (JsonNode item : data) {
            JsonNode vec = item.path("embedding");
            if (!vec.isArray() || vec.isEmpty()) {
                throw new BackendUnavailableException("compat embed vector invalid");
            }
            List<Double> v = new ArrayList<>();
            vec.forEach(n -> v.add(n.asDouble()));
            out.add(v);
        }
        return out;
    }

    private JsonNode call(String path, ObjectNode body) throws BackendUnavailableException {
        try {
            HttpRequest.Builder b = HttpRequest.newBuilder(URI.create(config.baseUrl() + path))
                .timeout(Duration.ofMillis(config.timeoutMs()))
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(body)));
            if (config.apiKey() != null && !config.apiKey().isBlank()) {
                b.header("Authorization", "Bearer " + config.apiKey());
            }
            HttpResponse<String> res = http.send(b.build(), HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() / 100 != 2) {
                throw new BackendUnavailableException("compat status " + res.statusCode());
            }
            return JSON.readTree(res.body());
        } catch (IOException e) {
            throw new BackendUnavailableException("compat io: " + e.getClass().getSimpleName());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new BackendUnavailableException("interrupted");
        } catch (RuntimeException e) {
            throw new BackendUnavailableException("compat error: " + e.getClass().getSimpleName());
        }
    }
}
