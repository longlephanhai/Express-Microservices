import { startMicroservice } from "../../share/component/microservice";
import { setupOrderHexagon } from ".";

const PORT = process.env.ORDER_PORT || process.env.PORT || 3006;
const DB_NAME = process.env.DB_ORDER_NAME || process.env.DB_NAME || "order_db";

void startMicroservice({
    serviceName: "order-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setupOrderHexagon(db),
});
