import {
  applyCors,
  prisma,
  readJsonBody,
  resolveUser,
  sanitizeUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

interface SyncPayload {
  userId?: string;
  deviceId?: string;
  name?: string;
  district?: number;
  avatarId?: string;
  drops?: number;
  treesCount?: number;
  shrubsCount?: number;
  streakDays?: number;
  streakBest?: number;
  streakWilted?: boolean;
  lastWateredAt?: string | null;
  xp?: number;
  waterLevel?: number;
  healthLevel?: number;
  unlockedAvatars?: string[];
  ownedMerch?: unknown;
  lang?: string;
}

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;
  if (req.method !== 'POST') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const body = await readJsonBody<SyncPayload>(req);
    const userId = (body.userId ?? '').trim();
    const deviceId = (body.deviceId ?? '').trim();
    if (!userId && !deviceId) {
      return sendJson(res, 400, { error: 'userId or deviceId is required' });
    }

    const existing = await resolveUser({ userId, deviceId });

    const updated = await prisma.user.update({
      where: { id: existing.id },
      data: {
        ...(typeof body.name === 'string' && body.name.trim() ? { name: body.name.trim().slice(0, 80) } : {}),
        ...(typeof body.district === 'number' ? { district: Math.max(0, Math.min(11, Math.round(body.district))) } : {}),
        ...(typeof body.avatarId === 'string' ? { avatarId: body.avatarId } : {}),
        ...(typeof body.drops === 'number' ? { drops: Math.max(0, Math.round(body.drops)) } : {}),
        ...(typeof body.treesCount === 'number' ? { treesCount: Math.max(0, Math.round(body.treesCount)) } : {}),
        ...(typeof body.shrubsCount === 'number' ? { shrubsCount: Math.max(0, Math.round(body.shrubsCount)) } : {}),
        ...(typeof body.streakDays === 'number' ? { streakDays: Math.max(0, Math.round(body.streakDays)) } : {}),
        ...(typeof body.streakBest === 'number' ? { streakBest: Math.max(0, Math.round(body.streakBest)) } : {}),
        ...(typeof body.streakWilted === 'boolean' ? { streakWilted: body.streakWilted } : {}),
        ...(body.lastWateredAt ? { lastWateredAt: new Date(body.lastWateredAt) } : {}),
        ...(typeof body.xp === 'number' ? { xp: Math.max(0, Math.round(body.xp)) } : {}),
        ...(typeof body.waterLevel === 'number' ? { waterLevel: Math.max(0, Math.min(100, body.waterLevel)) } : {}),
        ...(typeof body.healthLevel === 'number' ? { healthLevel: Math.max(0, Math.min(100, body.healthLevel)) } : {}),
        ...(Array.isArray(body.unlockedAvatars) ? { unlockedAvatars: body.unlockedAvatars.map(String) } : {}),
        ...(body.ownedMerch !== undefined ? { ownedMerch: body.ownedMerch as object } : {}),
        ...(typeof body.lang === 'string' ? { lang: body.lang } : {}),
      },
    });

    return sendJson(res, 200, { ok: true, user: sanitizeUser(updated) });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Sync failed' });
  }
}
