import { startMicroservice } from "../../share/component/microservice";
import { setUpProductHexagon } from "./index";
import { RPCBrandQueryRepository, RPCCategoryQueryRepository } from "./insfra/repository/rpc";

const PORT = process.env.PRODUCT_PORT || process.env.PORT || 3003;
const DB_NAME = process.env.DB_PRODUCT_NAME || process.env.DB_NAME || "product_db";
const BRAND_SERVICE_URL = process.env.BRAND_SERVICE_URL || "http://localhost:3001";
const CATEGORY_SERVICE_URL = process.env.CATEGORY_SERVICE_URL || "http://localhost:3002";

const brandRpcRepo = new RPCBrandQueryRepository(BRAND_SERVICE_URL);
const categoryRpcRepo = new RPCCategoryQueryRepository(CATEGORY_SERVICE_URL);

void startMicroservice({
    serviceName: "product-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setUpProductHexagon(db, brandRpcRepo, categoryRpcRepo),
    onReady: () => {
        console.log(`[product-service] RPC Brand Target: ${BRAND_SERVICE_URL}`);
        console.log(`[product-service] RPC Category Target: ${CATEGORY_SERVICE_URL}`);
    },
});
