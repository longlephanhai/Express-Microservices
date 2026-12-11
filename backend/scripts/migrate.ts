import "../src/share/component/env";
import { Sequelize } from "sequelize";
import { createSequelize } from "../src/share/component/sequelize";
import { init as initBrand } from "../src/modules/brand/infras/repository/sequelize/dto";
import { init as initCategory } from "../src/modules/category/infras/repository/dto";
import { init as initProduct } from "../src/modules/product/insfra/repository/mysql/dto";
import { init as initUser } from "../src/modules/user/infras/repository/mysql/dto";
import { init as initCart } from "../src/modules/cart/infras/repository/dto";
import { init as initOrder } from "../src/modules/orders/infras/repository/sequelize/dto";

type ServiceKey = "brand" | "category" | "product" | "user" | "cart" | "order";

interface ServiceMigration {
    key: ServiceKey;
    dbEnv: string;
    defaultDb: string;
    init: (db: Sequelize) => void;
    tables: string[];
}

const SERVICES: ServiceMigration[] = [
    {
        key: "brand",
        dbEnv: "DB_BRAND_NAME",
        defaultDb: "brand_db",
        init: initBrand,
        tables: ["brands"],
    },
    {
        key: "category",
        dbEnv: "DB_CATEGORY_NAME",
        defaultDb: "category_db",
        init: initCategory,
        tables: ["categories"],
    },
    {
        key: "product",
        dbEnv: "DB_PRODUCT_NAME",
        defaultDb: "product_db",
        init: initProduct,
        tables: ["products"],
    },
    {
        key: "user",
        dbEnv: "DB_USER_NAME",
        defaultDb: "user_db",
        init: initUser,
        tables: ["users"],
    },
    {
        key: "cart",
        dbEnv: "DB_CART_NAME",
        defaultDb: "cart_db",
        init: initCart,
        tables: ["carts"],
    },
    {
        key: "order",
        dbEnv: "DB_ORDER_NAME",
        defaultDb: "order_db",
        init: initOrder,
        tables: ["orders", "order_items"],
    },
];

function getArgValue(prefix: string): string | undefined {
    const match = process.argv.find((arg) => arg.startsWith(prefix));
    return match ? match.slice(prefix.length) : undefined;
}

async function migrate() {
    const targetService = getArgValue("--service=") || process.env.MIGRATE_SERVICE || "all";
    const singleDbMode = process.argv.includes("--single-db") || process.env.SINGLE_DB === "true";
    const useAlter = process.argv.includes("--alter") || process.env.DB_SYNC_ALTER === "true";

    const selected =
        targetService === "all"
            ? SERVICES
            : SERVICES.filter((svc) => svc.key === targetService);

    if (selected.length === 0) {
        console.error(
            `Invalid --service=${targetService}. Expected one of: all, ${SERVICES.map((s) => s.key).join(", ")}`
        );
        process.exit(1);
    }

    const openedDbs: Sequelize[] = [];

    try {
        console.log(
            `[Migrate] Starting migration (target=${targetService}, singleDb=${singleDbMode}, alter=${useAlter})...`
        );

        for (const svc of selected) {
            const dbName = singleDbMode
                ? process.env.DB_NAME || "demo"
                : process.env[svc.dbEnv] || svc.defaultDb;

            const db = createSequelize(dbName);
            openedDbs.push(db);

            await db.authenticate();
            svc.init(db);
            await db.sync({ alter: useAlter });

            console.log(
                `[Migrate] [${svc.key}] Synchronized (${dbName}): ${svc.tables.join(", ")}`
            );
        }

        await Promise.all(openedDbs.map((db) => db.close()));
        process.exit(0);
    } catch (error) {
        console.error("[Migrate] Database migration failed:", error);
        await Promise.allSettled(openedDbs.map((db) => db.close()));
        process.exit(1);
    }
}

void migrate();
