import crypto from "crypto";
import { Request, Response, NextFunction } from "express";
import jwt, { JwtPayload } from "jsonwebtoken";
import { getInternalServiceSecret, getJwtSecret } from "../component/env";

export interface Requester {
    sub: string;
    role: string;
    [key: string]: any;
}

declare global {
    namespace Express {
        interface Request {
            userId?: string;
            userRole?: string;
            requester?: Requester;
        }
    }
}

function safeEqual(a: string, b: string): boolean {
    const bufA = Buffer.from(a);
    const bufB = Buffer.from(b);
    if (bufA.length !== bufB.length) {
        return false;
    }
    return crypto.timingSafeEqual(bufA, bufB);
}

export const authMiddleware = (req: Request, res: Response, next: NextFunction): void => {
    const internalHeader = req.headers["x-internal-service"];
    const forwardedUserId = req.headers["x-user-id"];
    const forwardedUserRole = req.headers["x-user-role"];

    const hasValidInternalSecret =
        typeof internalHeader === "string" &&
        internalHeader.length > 0 &&
        safeEqual(internalHeader, getInternalServiceSecret());

    // Forwarded user identity is ONLY trusted when accompanied by a verified internal service secret
    if (typeof forwardedUserId === "string" && forwardedUserId.length > 0) {
        if (!hasValidInternalSecret) {
            res.status(401).json({
                message: "Unauthorized: Invalid internal service credentials",
            });
            return;
        }

        const role =
            typeof forwardedUserRole === "string" && forwardedUserRole.length > 0
                ? forwardedUserRole
                : "user";
        req.userId = forwardedUserId;
        req.userRole = role;
        req.requester = { sub: forwardedUserId, role };
        next();
        return;
    }

    if (hasValidInternalSecret) {
        req.userId = "internal-system";
        req.userRole = "admin";
        req.requester = {
            sub: "internal-system",
            role: "admin",
        };
        next();
        return;
    }

    const authHeader = req.headers.authorization;

    if (!authHeader) {
        res.status(401).json({
            message: "Unauthorized: Missing Authorization header",
        });
        return;
    }

    const parts = authHeader.split(" ");
    if (parts.length !== 2 || parts[0] !== "Bearer") {
        res.status(401).json({
            message: "Unauthorized: Invalid authorization format. Expected 'Bearer <token>'",
        });
        return;
    }

    const token = parts[1];
    if (!token) {
        res.status(401).json({
            message: "Unauthorized: Token is missing",
        });
        return;
    }

    try {
        const decoded = jwt.verify(token, getJwtSecret()) as JwtPayload;

        const sub = decoded.sub as string;
        const role = (decoded.role || "user") as string;

        req.userId = sub;
        req.userRole = role;
        req.requester = {
            sub,
            role,
            ...decoded,
        };

        next();
    } catch (error: any) {
        if (error.name === "TokenExpiredError") {
            res.status(401).json({
                message: "Unauthorized: Token has expired",
            });
            return;
        }

        res.status(401).json({
            message: "Unauthorized: Invalid token",
        });
        return;
    }
};

export const requireRoles = (...roles: string[]) => {
    return (req: Request, res: Response, next: NextFunction): void => {
        const userRole = req.userRole || req.requester?.role;

        if (!userRole) {
            res.status(401).json({
                message: "Unauthorized: User not authenticated",
            });
            return;
        }

        if (roles.length > 0 && !roles.includes(userRole)) {
            res.status(403).json({
                message: "Forbidden: You do not have permission to access this resource",
            });
            return;
        }

        next();
    };
};
