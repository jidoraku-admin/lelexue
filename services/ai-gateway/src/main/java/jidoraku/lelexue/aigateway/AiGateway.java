package jidoraku.lelexue.aigateway;

import java.time.Clock;
import java.util.List;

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
    private final ContentIndex index = new ContentIndex();

    public AiGateway(StudentDataDetector detector, RateLimiter limiter, ModelBackend cloud,
                     ModelBackend privateBackend, AuditLog audit, Clock clock) {
        this.detector = detector;
        this.limiter = limiter;
        this.cloud = cloud;
        this.privateBackend = privateBackend;
        this.audit = audit;
        this.clock = clock;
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

    /** 建索引：先向量化（同 embed 规则），成功后按 ids 与 texts 一一对应写入该学科索引。 */
    public EmbedResult indexContent(GatewayRequest req, List<String> ids) {
        if (ids == null || ids.size() != req.texts().size()) {
            return new EmbedResult(Status.REJECTED, Route.NONE, null, List.of("ids-mismatch"));
        }
        EmbedResult r = embed(req);
        if (r.status() == Status.OK && r.vectors().size() == ids.size()) {
            for (int i = 0; i < ids.size(); i++) {
                index.put(req.subject(), ids.get(i), req.texts().get(i), r.vectors().get(i));
            }
        }
        return r;
    }

    /** 检索：texts 仅一条查询；查询按 embed 规则判定与向量化，只在请求学科的索引内检索。 */
    public RetrieveResult retrieve(GatewayRequest req, int topK) {
        if (req.texts().size() != 1) {
            return new RetrieveResult(Status.REJECTED, Route.NONE, null, List.of("QueryRequired"));
        }
        EmbedResult r = embed(req);
        if (r.status() != Status.OK || r.vectors().isEmpty()) {
            return new RetrieveResult(r.status(), r.route(), null, r.rejectedFields());
        }
        return new RetrieveResult(Status.OK, Route.CLOUD,
            index.search(req.subject(), r.vectors().get(0), topK), List.of());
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
