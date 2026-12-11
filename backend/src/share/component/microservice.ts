import http from "http";
import express, { Express, Router } from "express";
import { Sequelize } from "sequelize";
import { getInternalServiceSecret, getJwtSecret } from "./env";
import { createSequelize, syncDatabase } from "./sequelize";
import { requestIdMiddleware, securityHeadersMiddleware } from "./security";

export interface MicroserviceBootstrapOptions {
    serviceName: string;
    port: number | string;
    dbName?: string;
    setupRouter: (db: Sequelize) => Router;
    onReady?: () => void;
}

export function registerGracefulShutdown(
    label: string,
    server: http.Server,
    db?: Sequelize
): void {
    let shuttingDown = false;

    const shutdown = async (signal: string) => {
        if (shuttingDown) return;
        shuttingDown = true;
        console.log(`[${label}] Received ${signal}. Starting graceful shutdown...`);

        const forceTimer = setTimeout(() => {
            console.error(`[${label}] Forced shutdown after timeout.`);
            process.exit(1);
        }, 10_000);
        forceTimer.unref();

        server.close(async (closeErr) => {
            if (closeErr) {
                console.error(`[${label}] Error closing HTTP server:`, closeErr);
            }
            if (db) {
                try {
                    await db.close();
                    console.log(`[${label}] Database connection pool closed.`);
                } catch (dbErr) {
                    console.error(`[${label}] Error closing DB pool:`, dbErr);
                }
            }
            console.log(`[${label}] Shutdown complete.`);
            process.exit(closeErr ? 1 : 0);
        });
    };

    process.on("SIGTERM", () => void shutdown("SIGTERM"));
    process.on("SIGINT", () => void shutdown("SIGINT"));
}

export async function startMicroservice(options: MicroserviceBootstrapOptions): Promise<void> {
    const { serviceName, port, dbName, setupRouter, onReady } = options;

    try {
        // Fail-fast if required production secrets are missing
        getJwtSecret();
        getInternalServiceSecret();

        const db = createSequelize(dbName);
        await db.authenticate();
        console.log(`[${serviceName}] Database connected successfully (${dbName}).`);

        const app: Express = express();
        app.disable("x-powered-by");
        app.use(securityHeadersMiddleware);
        app.use(requestIdMiddleware);
        app.use(express.json({ limit: "1mb" }));

        app.get("/health", async (_req, res) => {
            try {
                await db.authenticate();
                res.json({ service: serviceName, status: "ok", db: "up" });
            } catch (error) {
                console.error(`[${serviceName}] Healthcheck DB error:`, error);
                res.status(503).json({ service: serviceName, status: "degraded", db: "down" });
            }
        });

        app.use("/v1", setupRouter(db));
        await syncDatabase(db);

        const server = app.listen(port, () => {
            console.log(`[${serviceName}] Running at http://localhost:${port}`);
            onReady?.();
        });

        registerGracefulShutdown(serviceName, server, db);
    } catch (error) {
        console.error(`[${serviceName}] Failed to start:`, error);
        process.exit(1);
    }
}

