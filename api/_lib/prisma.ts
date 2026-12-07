import { PrismaClient } from '@prisma/client';
import { createHash, randomBytes, timingSafeEqual } from 'node:crypto';
import type { IncomingMessage, ServerResponse } from 'node:http';

const globalForPrisma = globalThis as unknown as { __prisma?: PrismaClient };

export const prisma =
  globalForPrisma.__prisma ??
  new PrismaClient({
    log: process.env.NODE_ENV === 'development' ? ['warn', 'error'] : ['error'],
  });

if (process.env.NODE_ENV !== 'production') {
  globalForPrisma.__prisma = prisma;
}

export type ApiReq = IncomingMessage & {
  query?: Record<string, string | string[] | undefined>;
  body?: unknown;
};
export type ApiRes = ServerResponse & {
  status?: (code: number) => ApiRes;
  json?: (data: unknown) => void;
};

export function applyCors(req: ApiReq, res: ApiRes): boolean {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  if (req.method === 'OPTIONS') {
    res.statusCode = 204;
    res.end();
    return true;
  }
  return false;
}

export function sendJson(res: ApiRes, statusCode: number, data: unknown): void {
  res.statusCode = statusCode;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.end(JSON.stringify(data));
}

export async function readJsonBody<T = Record<string, unknown>>(req: ApiReq): Promise<T> {
  if (req.body && typeof req.body === 'object') {
    return req.body as T;
  }
  if (typeof req.body === 'string') {
    return (req.body ? JSON.parse(req.body) : {}) as T;
  }
  const chunks: Buffer[] = [];
  for await (const chunk of req) {
    chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
  }
  const raw = Buffer.concat(chunks).toString('utf8').trim();
  if (!raw) return {} as T;
  return JSON.parse(raw) as T;
}

export function getQueryParam(req: ApiReq, key: string): string {
  const direct = req.query?.[key];
  if (Array.isArray(direct)) return direct[0] ?? '';
  if (typeof direct === 'string') return direct;
  const u = new URL(req.url || '/', 'http://localhost');
  return u.searchParams.get(key) ?? '';
}

export async function ensureUserByDevice(deviceId: string) {
  const cleanId = deviceId.trim().slice(0, 128);
  if (!cleanId) throw new Error('deviceId is required');
  return prisma.user.upsert({
    where: { deviceId: cleanId },
    update: {},
    create: {
      deviceId: cleanId,
      name: 'Guest',
      unlockedAvatars: ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'],
    },
  });
}

export async function resolveUser(opts: { userId?: string; deviceId?: string }) {
  const cleanUserId = (opts.userId ?? '').trim();
  if (cleanUserId) {
    const found = await prisma.user.findUnique({ where: { id: cleanUserId } });
    if (found) return found;
  }
  const cleanDeviceId = (opts.deviceId ?? '').trim() || 'guest_default';
  return ensureUserByDevice(cleanDeviceId);
}

export function hashPassword(password: string): string {
  const salt = randomBytes(16).toString('hex');
  const hash = createHash('sha256').update(`${salt}:${password}`).digest('hex');
  return `${salt}:${hash}`;
}

export function verifyPassword(password: string, stored: string): boolean {
  const parts = stored.split(':');
  if (parts.length !== 2) return false;
  const [salt, expectedHex] = parts;
  if (!salt || !expectedHex) return false;
  const actualHex = createHash('sha256').update(`${salt}:${password}`).digest('hex');
  const a = Buffer.from(actualHex, 'hex');
  const b = Buffer.from(expectedHex, 'hex');
  return a.length === b.length && timingSafeEqual(a, b);
}

export function sanitizeUser<T extends { passwordHash?: string | null }>(user: T): Omit<T, 'passwordHash'> {
  const { passwordHash: _removed, ...rest } = user;
  return rest;
}
