import crypto from "crypto";
import { Request, Response, NextFunction } from "express";
import { isProduction } from "./env";

export function securityHeadersMiddleware(req: Request, res: Response, next: NextFunction): void {
    res.setHeader("X-Content-Type-Options", "nosniff");
    res.setHeader("X-Frame-Options", "DENY");
    res.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
    res.setHeader("X-XSS-Protection", "0");
    if (isProduction()) {
        res.setHeader("Strict-Transport-Security", "max-age=31536000; includeSubDomains");
    }
    next();
}

export function requestIdMiddleware(req: Request, res: Response, next: NextFunction): void {
    const incomingId = req.headers["x-request-id"];
    const requestId =
        typeof incomingId === "string" && incomingId.trim().length > 0
            ? incomingId.trim()
            : crypto.randomUUID();
    req.headers["x-request-id"] = requestId;
    res.setHeader("X-Request-Id", requestId);
    next();
}

interface RateLimitOptions {
    windowMs: number;
    max: number;
}

export function createRateLimiter({ windowMs, max }: RateLimitOptions) {
    const hits = new Map<string, { count: number; resetAt: number }>();

    const cleanupTimer = setInterval(() => {
        const now = Date.now();
        for (const [key, entry] of hits.entries()) {
            if (entry.resetAt <= now) {
                hits.delete(key);
            }
        }
    }, Math.max(windowMs, 60_000));
    cleanupTimer.unref();

    return (req: Request, res: Response, next: NextFunction): void => {
        const key = req.ip || req.socket.remoteAddress || "unknown";
        const now = Date.now();
        const existing = hits.get(key);

        if (!existing || existing.resetAt <= now) {
            hits.set(key, { count: 1, resetAt: now + windowMs });
            res.setHeader("X-RateLimit-Limit", String(max));
            res.setHeader("X-RateLimit-Remaining", String(Math.max(0, max - 1)));
            next();
            return;
        }

        existing.count += 1;
        const remaining = Math.max(0, max - existing.count);
        res.setHeader("X-RateLimit-Limit", String(max));
        res.setHeader("X-RateLimit-Remaining", String(remaining));
        res.setHeader("X-RateLimit-Reset", String(Math.ceil(existing.resetAt / 1000)));

        if (existing.count > max) {
            res.status(429).json({
                message: "Too Many Requests: Please slow down and try again later.",
            });
            return;
        }

        next();
    };
}

