import { startMicroservice } from "../../share/component/microservice";
import { setupUserHexagon } from "./index";

const PORT = process.env.USER_PORT || process.env.PORT || 3004;
const DB_NAME = process.env.DB_USER_NAME || process.env.DB_NAME || "user_db";

void startMicroservice({
    serviceName: "user-service",
    port: PORT,
    dbName: DB_NAME,
    setupRouter: (db) => setupUserHexagon(db),
});
