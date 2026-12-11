import { startMicroservice } from "../../share/component/microservice";
import { setupCartHexagon } from ".";

const PORT = process.env.CART_PORT || process.env.PORT || 3005;
const DB_NAME = process.env.DB_CART_NAME || process.env.DB_NAME || "cart_db";

void startMicroservice({
    serviceName: "cart-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setupCartHexagon(db),
});
