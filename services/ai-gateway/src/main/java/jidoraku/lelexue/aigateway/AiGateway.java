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
