package jidoraku.lelexue.aigateway;

import java.time.Clock;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 路由：判定出错或无法判断按命中处理；命中不得走 cloud；
 * private 通道第一期为占位（NOT_AVAILABLE）；调用方无法选择通道（第 4 节）。
 */
public final class AiGateway {
    private final StudentDataDetector detector;
    private final RateLimiter limiter;
    private final ModelBackend cloud;
    private final ModelBackend privateBackend; // 可为 null：第一期未部署
    private final AuditLog audit;
    private final Clock clock;
    private ContentIndex index; // 可为 null：未配置索引时 retrieve 返回 NOT_AVAILABLE

    public AiGateway(StudentDataDetector detector, RateLimiter limiter, ModelBackend cloud,
                     ModelBackend privateBackend, AuditLog audit, Clock clock) {
        this.detector = detector;
        this.limiter = limiter;
        this.cloud = cloud;
        this.privateBackend = privateBackend;
        this.audit = audit;
        this.clock = clock;
    }

    public AiGateway withIndex(ContentIndex contentIndex) {
        this.index = contentIndex;
        return this;
    }

    /**
     * 检索学科内容索引：query 先走 embed 通道（同样的学生数据判定、限流、审计），
     * filter 的键名并入字段名扫描；只在 subject 的索引内检索。
     */
    public RetrieveResult retrieve(String subject, String query, Map<String, String> filter, int topK) {
        Map<String, String> f = filter == null ? Map.of() : filter;
        if (index == null) {
            return new RetrieveResult(Status.NOT_AVAILABLE, Route.NONE, null, List.of());
        }
        EmbedResult e = embed(new GatewayRequest(subject, Purpose.EMBED_CONTENT, null,
            new ArrayList<>(f.keySet()), List.of(query), Map.of()));
        if (e.status() != Status.OK || e.vectors().isEmpty()) {
            return new RetrieveResult(e.status() == Status.OK ? Status.DEGRADED : e.status(), e.route(), null,
                e.rejectedFields());
        }
        return new RetrieveResult(Status.OK, e.route(), index.search(subject, e.vectors().get(0), f, topK), List.of());
    }

    public GatewayResult complete(GatewayRequest req) {
        long t0 = clock.millis();
        List<String> hits = List.of();
        GatewayResult res;
        try {
            hits = detector.detect(req);
            res = route(req, hits);
        } catch (RuntimeException e) {
            res = new GatewayResult(Status.REJECTED, Route.NONE, null, List.of("detector-error"));
            hits = List.of("detector-error");
        }
        audit.record(new AuditLog.Entry(req.subject(), req.purpose(), res.route(), res.status(),
            clock.millis() - t0, hits));
        return res;
    }

    /** 向量化：仅 EMBED_CONTENT 用途，只走 cloud；命中学生数据或其他用途一律拒绝，不调用后端。 */
    public EmbedResult embed(GatewayRequest req) {
        long t0 = clock.millis();
        List<String> hits = List.of();
        EmbedResult res;
        try {
            hits = detector.detect(req);
            res = routeEmbed(req, hits);
        } catch (RuntimeException e) {
            res = new EmbedResult(Status.REJECTED, Route.NONE, null, List.of("detector-error"));
            hits = List.of("detector-error");
        }
        audit.record(new AuditLog.Entry(req.subject(), req.purpose(), res.route(), res.status(),
            clock.millis() - t0, hits));
        return res;
    }

    private EmbedResult routeEmbed(GatewayRequest req, List<String> hits) {
        if (!hits.isEmpty()) {
            return new EmbedResult(Status.REJECTED, Route.NONE, null, hits);
        }
        if (req.purpose() != Purpose.EMBED_CONTENT) {
            return new EmbedResult(Status.REJECTED, Route.NONE, null, List.of("PurposeNotAllowed"));
        }
        if (!limiter.tryAcquire(req.subject(), req.purpose())) {
            return new EmbedResult(Status.RATE_LIMITED, Route.CLOUD, null, List.of());
        }
        try {
            return new EmbedResult(Status.OK, Route.CLOUD, cloud.embed(req), List.of());
        } catch (ModelBackend.BackendUnavailableException e) {
            return new EmbedResult(Status.DEGRADED, Route.CLOUD, null, List.of());
        }
    }

    private GatewayResult route(GatewayRequest req, List<String> hits) {
        if (!hits.isEmpty()) {
            // 带 userId 的离线用途视为误用，直接拒绝
            if (req.userId() != null && req.purpose().cloudAllowed()) {
                return new GatewayResult(Status.REJECTED, Route.NONE, null, hits);
            }
            if (privateBackend == null) {
                return new GatewayResult(Status.NOT_AVAILABLE, Route.PRIVATE, null, hits);
            }
            return call(privateBackend, Route.PRIVATE, req);
        }
        if (!req.purpose().cloudAllowed()) {
            return new GatewayResult(Status.REJECTED, Route.NONE, null, List.of("PurposeNotAllowed"));
        }
        return call(cloud, Route.CLOUD, req);
    }

    private GatewayResult call(ModelBackend b, Route route, GatewayRequest req) {
        if (!limiter.tryAcquire(req.subject(), req.purpose())) {
            return new GatewayResult(Status.RATE_LIMITED, route, null, List.of());
        }
        try {
            return new GatewayResult(Status.OK, route, b.complete(req), List.of());
        } catch (ModelBackend.BackendUnavailableException e) {
            return new GatewayResult(Status.DEGRADED, route, null, List.of());
        }
    }
}
