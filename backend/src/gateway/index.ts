import express, { Request, Response } from "express";
import cors from "cors";
import axios, { AxiosResponse } from "axios";
import {
    getCorsOrigins,
    getInternalServiceSecret,
    getJwtSecret,
    isProduction,
} from "../share/component/env";
import { registerGracefulShutdown } from "../share/component/microservice";
import {
    createRateLimiter,
    requestIdMiddleware,
    securityHeadersMiddleware,
} from "../share/component/security";
import { setupSwagger } from "../docs/swagger";
import { authMiddleware } from "../share/middleware/auth";

// Fail-fast on startup if required production secrets are missing
const INTERNAL_SECRET = getInternalServiceSecret();
getJwtSecret();

const app = express();
const PORT = process.env.GATEWAY_PORT || process.env.PORT || 3000;
const UPSTREAM_TIMEOUT_MS = parseInt(process.env.UPSTREAM_TIMEOUT_MS || "10000", 10);

const BRAND_SERVICE_URL = process.env.BRAND_SERVICE_URL || "http://localhost:3001";
const CATEGORY_SERVICE_URL = process.env.CATEGORY_SERVICE_URL || "http://localhost:3002";
const PRODUCT_SERVICE_URL = process.env.PRODUCT_SERVICE_URL || "http://localhost:3003";
const USER_SERVICE_URL = process.env.USER_SERVICE_URL || "http://localhost:3004";
const CART_SERVICE_URL = process.env.CART_SERVICE_URL || "http://localhost:3005";
const ORDER_SERVICE_URL = process.env.ORDER_SERVICE_URL || "http://localhost:3006";

app.set("trust proxy", 1);
app.disable("x-powered-by");

app.use(securityHeadersMiddleware);
app.use(requestIdMiddleware);

const allowedOrigins = getCorsOrigins();
app.use(
    cors({
        origin: (origin, callback) => {
            if (!origin || allowedOrigins === "*") {
                callback(null, true);
                return;
            }
            if (allowedOrigins.includes(origin)) {
                callback(null, true);
                return;
            }
            callback(new Error("CORS: Origin not allowed"));
        },
        credentials: true,
    })
);

app.use(express.json({ limit: "1mb" }));

const rateLimitMax = parseInt(process.env.GATEWAY_RATE_LIMIT_MAX || "120", 10);
app.use(
    "/v1",
    createRateLimiter({
        windowMs: 60_000,
        max: Number.isNaN(rateLimitMax) ? 120 : rateLimitMax,
    })
);

if (!isProduction() || process.env.ENABLE_SWAGGER === "true") {
    setupSwagger(app);
}

app.get("/health", async (req: Request, res: Response) => {
    const upstreams = {
        brand: BRAND_SERVICE_URL,
        category: CATEGORY_SERVICE_URL,
        product: PRODUCT_SERVICE_URL,
        user: USER_SERVICE_URL,
        cart: CART_SERVICE_URL,
        order: ORDER_SERVICE_URL,
    };

    if (req.query.deep !== "true") {
        res.json({
            service: "api-gateway",
            status: "ok",
            upstreams,
        });
        return;
    }

    const checks = await Promise.all(
        Object.entries(upstreams).map(async ([name, url]) => {
            try {
                const resp = await axios.get(`${url}/health`, { timeout: 2500 });
                return [name, resp.status >= 200 && resp.status < 300 ? "up" : "degraded"] as const;
            } catch {
                return [name, "down"] as const;
            }
        })
    );

    const upstreamStatus = Object.fromEntries(checks);
    const allUp = Object.values(upstreamStatus).every((status) => status === "up");

    res.status(allUp ? 200 : 503).json({
        service: "api-gateway",
        status: allUp ? "ok" : "degraded",
        upstreams: upstreamStatus,
    });
});

function createServiceProxy(targetBaseUrl: string) {
    return async (req: Request, res: Response) => {
        const targetUrl = `${targetBaseUrl}${req.originalUrl}`;
        const headers: Record<string, any> = { ...req.headers };

        // Strip hop-by-hop and untrusted identity headers from external clients
        delete headers["host"];
        delete headers["content-length"];
        delete headers["x-user-id"];
        delete headers["x-user-role"];
        delete headers["x-internal-service"];

        headers["x-internal-service"] = INTERNAL_SECRET;
        if (req.headers["x-request-id"]) {
            headers["x-request-id"] = req.headers["x-request-id"];
        }

        if (req.userId) {
            headers["x-user-id"] = req.userId;
            headers["x-user-role"] = req.userRole || "user";
        }

        try {
            const response: AxiosResponse = await axios({
                method: req.method,
                url: targetUrl,
                data: req.body,
                headers,
                timeout: Number.isNaN(UPSTREAM_TIMEOUT_MS) ? 10000 : UPSTREAM_TIMEOUT_MS,
                validateStatus: () => true,
            });

            res.status(response.status);

            const contentType = response.headers["content-type"];
            if (typeof contentType === "string") {
                res.setHeader("content-type", contentType);
            }

            res.send(response.data);
        } catch (error: any) {
            console.error(
                `[API Gateway] [${req.headers["x-request-id"]}] Proxy error for ${targetUrl}:`,
                error.message
            );
            res.status(502).json(
                isProduction()
                    ? { message: "Bad Gateway: Upstream service unavailable" }
                    : {
                          message: `Bad Gateway: Unable to connect to upstream service at ${targetBaseUrl}`,
                          error: error.message,
                      }
            );
        }
    };
}

// 1. Routes that handle their own granular auth (Public GET, protected POST/PATCH/DELETE)
app.use("/v1/auth", createServiceProxy(USER_SERVICE_URL));
app.use("/v1/brands", createServiceProxy(BRAND_SERVICE_URL));
app.use("/v1/categories", createServiceProxy(CATEGORY_SERVICE_URL));
app.use("/v1/products", createServiceProxy(PRODUCT_SERVICE_URL));

// 2. Fully protected routes requiring authentication at gateway level
app.use("/v1/users", authMiddleware, createServiceProxy(USER_SERVICE_URL));
app.use("/v1/carts", authMiddleware, createServiceProxy(CART_SERVICE_URL));
app.use("/v1/orders", authMiddleware, createServiceProxy(ORDER_SERVICE_URL));
app.use("/v1/order-items", authMiddleware, createServiceProxy(ORDER_SERVICE_URL));

app.get("/", (_req: Request, res: Response) => {
    res.json({ service: "api-gateway", status: "ok" });
});

const server = app.listen(PORT, () => {
    console.log(`[API Gateway] Running at http://localhost:${PORT}`);
    if (!isProduction() || process.env.ENABLE_SWAGGER === "true") {
        console.log(`[API Gateway] Swagger Docs: http://localhost:${PORT}/api-docs`);
    }
});

registerGracefulShutdown("API Gateway", server);
