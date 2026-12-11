import dotenv from "dotenv";
import path from "path";
import fs from "fs";

const INSECURE_PLACEHOLDER_SECRET = "just_jwt_secret_key";
let warnedDevFallback = false;

export function loadEnv(): void {
    const nodeEnv = process.env.NODE_ENV || "development";

    const envFiles = [
        `.env.${nodeEnv}.local`,
        `.env.${nodeEnv}`,
        `.env.local`,
        `.env`,
    ];

    let loadedAny = false;
    for (const file of envFiles) {
        const fullPath = path.resolve(process.cwd(), file);
        if (fs.existsSync(fullPath)) {
            dotenv.config({ path: fullPath });
            loadedAny = true;
        }
    }

    if (!loadedAny) {
        dotenv.config();
    }
}

export function isProduction(): boolean {
    return process.env.NODE_ENV === "production";
}

function resolveSecret(envNames: string[], label: string): string {
    for (const name of envNames) {
        const val = process.env[name];
        if (val && val !== INSECURE_PLACEHOLDER_SECRET) {
            return val;
        }
    }

    if (isProduction()) {
        throw new Error(`[Security] Missing required ${label} (${envNames.join(" or ")}) in production.`);
    }

    if (!warnedDevFallback) {
        console.warn(`[Security] Warning: ${label} not set; using development-only ephemeral fallback.`);
        warnedDevFallback = true;
    }
    return "dev_only_non_prod_secret";
}

export function getJwtSecret(): string {
    return resolveSecret(["JWT_SECRET"], "JWT_SECRET");
}

export function getInternalServiceSecret(): string {
    return resolveSecret(
        ["INTERNAL_SERVICE_SECRET", "INTERNAL_SERVICE_KEY", "JWT_SECRET"],
        "INTERNAL_SERVICE_SECRET"
    );
}

export function getCorsOrigins(): string[] | "*" {
    const raw = process.env.CORS_ORIGIN?.trim();
    if (!raw) {
        return isProduction() ? [] : "*";
    }
    if (raw === "*") {
        return "*";
    }
    return raw
        .split(",")
        .map((origin) => origin.trim())
        .filter(Boolean);
}

// Auto-load on import
loadEnv();
