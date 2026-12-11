import axios from "axios";
import { getInternalServiceSecret } from "../../../../../share/component/env";
import { IBrandQueryRepository, ICategoryQueryRepository } from "../../../interface";
import {
    ProductBrand,
    ProductBrandSchema,
    ProductCategory,
    ProductCategorySchema,
} from "../../../model/product";

const RPC_TIMEOUT_MS = parseInt(process.env.RPC_TIMEOUT_MS || "5000", 10);

export class RPCBrandQueryRepository implements IBrandQueryRepository {
    constructor(
        private readonly serviceUrl: string = process.env.BRAND_SERVICE_URL || "http://localhost:3001"
    ) {}

    async get(id: string): Promise<ProductBrand | null> {
        try {
            const res = await axios.get(`${this.serviceUrl}/v1/brands/${id}`, {
                headers: { "x-internal-service": getInternalServiceSecret() },
                timeout: Number.isNaN(RPC_TIMEOUT_MS) ? 5000 : RPC_TIMEOUT_MS,
            });
            if (!res.data?.data) {
                return null;
            }
            return ProductBrandSchema.parse(res.data.data);
        } catch (error: any) {
            console.error(`[RPCBrandQueryRepository] Failed to fetch brand ${id}:`, error.message);
            return null;
        }
    }
}

export class RPCCategoryQueryRepository implements ICategoryQueryRepository {
    constructor(
        private readonly serviceUrl: string = process.env.CATEGORY_SERVICE_URL || "http://localhost:3002"
    ) {}

    async get(id: string): Promise<ProductCategory | null> {
        try {
            const res = await axios.get(`${this.serviceUrl}/v1/categories/${id}`, {
                headers: { "x-internal-service": getInternalServiceSecret() },
                timeout: Number.isNaN(RPC_TIMEOUT_MS) ? 5000 : RPC_TIMEOUT_MS,
            });
            if (!res.data?.data) {
                return null;
            }
            return ProductCategorySchema.parse(res.data.data);
        } catch (error: any) {
            console.error(
                `[RPCCategoryQueryRepository] Failed to fetch category ${id}:`,
                error.message
            );
            return null;
        }
    }
}
