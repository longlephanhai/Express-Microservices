import { startMicroservice } from "../../share/component/microservice";
import { setupBrandHexagon } from "./index";

const PORT = process.env.BRAND_PORT || process.env.PORT || 3001;
const DB_NAME = process.env.DB_BRAND_NAME || process.env.DB_NAME || "brand_db";

void startMicroservice({
    serviceName: "brand-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setupBrandHexagon(db),
});
