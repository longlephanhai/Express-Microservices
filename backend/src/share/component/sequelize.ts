import fs from "fs";
import { Sequelize, Options } from "sequelize";
import "./env";

function buildDialectOptions(): Options["dialectOptions"] {
    if (process.env.DB_SSL !== "true") {
        return undefined;
    }

    const caPath = process.env.DB_SSL_CA_PATH;
    const sslConfig: Record<string, any> = {
        minVersion: "TLSv1.2",
        rejectUnauthorized: process.env.DB_SSL_REJECT_UNAUTHORIZED === "true",
    };

    if (caPath && fs.existsSync(caPath)) {
        sslConfig.ca = fs.readFileSync(caPath, "utf8");
        sslConfig.rejectUnauthorized = true;
    }

    return { ssl: sslConfig };
}

export function createSequelize(databaseName?: string) {
    const poolMax = parseInt(process.env.DB_POOL_MAX || "8", 10);

    return new Sequelize({
        database: databaseName || process.env.DB_NAME || "",
        username: process.env.DB_USERNAME || "",
        password: process.env.DB_PASSWORD || "",
        host: process.env.DB_HOST || "localhost",
        port: parseInt(process.env.DB_PORT as string, 10) || 3306,
        dialect: "mysql",
        dialectOptions: buildDialectOptions(),
        pool: {
            max: Number.isNaN(poolMax) ? 8 : poolMax,
            min: 1,
            acquire: 30000,
            idle: 10000,
            evict: 10000,
        },
        retry: {
            max: 3,
            match: [
                /Deadlock/i,
                /SequelizeConnectionError/,
                /SequelizeConnectionRefusedError/,
                /SequelizeHostNotFoundError/,
                /SequelizeHostNotReachableError/,
                /SequelizeConnectionTimedOutError/,
                /ECONNRESET/,
                /ETIMEDOUT/,
                /PROTOCOL_CONNECTION_LOST/,
            ],
        },
        logging: false,
    });
}

export const sequelize = createSequelize();

export async function syncDatabase(db: Sequelize = sequelize) {
    if (process.env.DB_SYNC_ALTER === "true" || process.env.DB_SYNC === "true") {
        try {
            console.log("[Database] Synchronizing table schema with Sequelize...");
            await db.sync({ alter: process.env.DB_SYNC_ALTER === "true" });
            console.log("[Database] All tables synchronized successfully!");
        } catch (error) {
            console.error("[Database] Error synchronizing table schema:", error);
            throw error;
        }
    }
}
