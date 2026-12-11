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
 * Cloudflare Workers AI 文本生成适配器（第一期 cloud 通道，决定 0076）。
 * 只发送 request.texts()（内容生产类文本）；网关已先于本类做学生数据判定。
 * 任何网络错误、非 2xx、success=false 都映射为 BackendUnavailableException，异常消息不含令牌与请求内容。
 */
public final class CloudflareBackend implements ModelBackend {
    private static final ObjectMapper JSON = new ObjectMapper();

    private final CloudflareConfig config;
    private final HttpClient http;

    public CloudflareBackend(CloudflareConfig config) {
        this(config, HttpClient.newBuilder()
            .connectTimeout(Duration.ofMillis(config.timeoutMs())).build());
    }

    CloudflareBackend(CloudflareConfig config, HttpClient http) {
        this.config = config;
        this.http = http;
    }

    @Override
    public String complete(GatewayRequest request) throws BackendUnavailableException {
        if (request.texts().isEmpty()) {
            throw new BackendUnavailableException("empty prompt");
        }
        try {
            HttpRequest httpReq = HttpRequest.newBuilder(URI.create(
                    config.baseUrl() + "/accounts/" + config.accountId() + "/ai/run/" + config.textModel()))
                .timeout(Duration.ofMillis(config.timeoutMs()))
                .header("Authorization", "Bearer " + config.apiToken())
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(body(request)))
                .build();
            HttpResponse<String> res = http.send(httpReq, HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() / 100 != 2) {
                throw new BackendUnavailableException("cloudflare status " + res.statusCode());
            }
            JsonNode root = JSON.readTree(res.body());
            if (!root.path("success").asBoolean(false)) {
                throw new BackendUnavailableException("cloudflare success=false");
            }
            JsonNode text = root.path("result").path("response");
            if (!text.isTextual()) {
                throw new BackendUnavailableException("cloudflare response missing");
            }
            return text.asText();
        } catch (IOException e) {
            throw new BackendUnavailableException("cloudflare io: " + e.getClass().getSimpleName());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new BackendUnavailableException("interrupted");
        } catch (RuntimeException e) {
            throw new BackendUnavailableException("cloudflare error: " + e.getClass().getSimpleName());
        }
    }

    @Override
    public List<List<Double>> embed(GatewayRequest request) throws BackendUnavailableException {
        if (request.texts().isEmpty()) {
            throw new BackendUnavailableException("empty input");
        }
        if (config.embedModel() == null || config.embedModel().isBlank()) {
            throw new BackendUnavailableException("embed model not configured");
        }
        try {
            ObjectNode body = JSON.createObjectNode();
            ArrayNode text = body.putArray("text");
            request.texts().forEach(text::add);
            HttpRequest httpReq = HttpRequest.newBuilder(URI.create(
                    config.baseUrl() + "/accounts/" + config.accountId() + "/ai/run/" + config.embedModel()))
                .timeout(Duration.ofMillis(config.timeoutMs()))
                .header("Authorization", "Bearer " + config.apiToken())
                .header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(body)))
                .build();
            HttpResponse<String> res = http.send(httpReq, HttpResponse.BodyHandlers.ofString());
            if (res.statusCode() / 100 != 2) {
                throw new BackendUnavailableException("cloudflare status " + res.statusCode());
            }
            JsonNode root = JSON.readTree(res.body());
            JsonNode data = root.path("result").path("data");
            if (!root.path("success").asBoolean(false) || !data.isArray()
                || data.size() != request.texts().size()) {
                throw new BackendUnavailableException("cloudflare embed response invalid");
            }
            List<List<Double>> out = new ArrayList<>();
            for (JsonNode vec : data) {
                if (!vec.isArray() || vec.isEmpty()) {
                    throw new BackendUnavailableException("cloudflare embed vector invalid");
                }
                List<Double> v = new ArrayList<>();
                vec.forEach(n -> v.add(n.asDouble()));
                out.add(v);
            }
            return out;
        } catch (IOException e) {
            throw new BackendUnavailableException("cloudflare io: " + e.getClass().getSimpleName());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new BackendUnavailableException("interrupted");
        } catch (RuntimeException e) {
            throw new BackendUnavailableException("cloudflare error: " + e.getClass().getSimpleName());
        }
    }

    private static String body(GatewayRequest request) throws IOException {
        ObjectNode root = JSON.createObjectNode();
        ArrayNode messages = root.putArray("messages");
        for (String t : request.texts()) {
            messages.addObject().put("role", "user").put("content", t);
        }
        return JSON.writeValueAsString(root);
    }
}
