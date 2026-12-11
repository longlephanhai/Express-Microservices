import { startMicroservice } from "../../share/component/microservice";
import { setupCategoryHexagon } from "./index";

const PORT = process.env.CATEGORY_PORT || process.env.PORT || 3002;
const DB_NAME = process.env.DB_CATEGORY_NAME || process.env.DB_NAME || "category_db";

void startMicroservice({
    serviceName: "category-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setupCategoryHexagon(db),
});
