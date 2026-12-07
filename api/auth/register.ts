import {
  applyCors,
  hashPassword,
  prisma,
  readJsonBody,
  sanitizeUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

interface RegisterPayload {
  name?: string;
  email?: string;
  password?: string;
  district?: number;
  avatarId?: string;
  deviceId?: string;
  drops?: number;
  treesCount?: number;
  shrubsCount?: number;
  streakDays?: number;
  streakBest?: number;
  xp?: number;
  unlockedAvatars?: string[];
  ownedMerch?: unknown;
  lang?: string;
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;
  if (req.method !== 'POST') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const body = await readJsonBody<RegisterPayload>(req);
    const email = (body.email ?? '').trim().toLowerCase();
    const password = body.password ?? '';
    const name = (body.name ?? '').trim().slice(0, 80);

    if (!email || !EMAIL_RE.test(email)) {
      return sendJson(res, 400, { error: 'Valid email is required' });
    }
    if (password.length < 6) {
      return sendJson(res, 400, { error: 'Password must be at least 6 characters' });
    }
    if (!name) {
      return sendJson(res, 400, { error: 'Name is required' });
    }

    const existingByEmail = await prisma.user.findUnique({ where: { email } });
    if (existingByEmail) {
      return sendJson(res, 409, { error: 'Email already registered' });
    }

    const passwordHash = hashPassword(password);
    const district = typeof body.district === 'number' ? Math.max(0, Math.min(11, Math.round(body.district))) : 0;
    const avatarId = typeof body.avatarId === 'string' && body.avatarId.trim() ? body.avatarId.trim() : 'sprout';
    const cleanDeviceId = (body.deviceId ?? '').trim().slice(0, 128);

    const guestData = {
      ...(typeof body.drops === 'number' ? { drops: Math.max(0, Math.round(body.drops)) } : {}),
      ...(typeof body.treesCount === 'number' ? { treesCount: Math.max(0, Math.round(body.treesCount)) } : {}),
      ...(typeof body.shrubsCount === 'number' ? { shrubsCount: Math.max(0, Math.round(body.shrubsCount)) } : {}),
      ...(typeof body.streakDays === 'number' ? { streakDays: Math.max(0, Math.round(body.streakDays)) } : {}),
      ...(typeof body.streakBest === 'number' ? { streakBest: Math.max(0, Math.round(body.streakBest)) } : {}),
      ...(typeof body.xp === 'number' ? { xp: Math.max(0, Math.round(body.xp)) } : {}),
      ...(Array.isArray(body.unlockedAvatars) && body.unlockedAvatars.length > 0
        ? { unlockedAvatars: body.unlockedAvatars.map(String) }
        : {}),
      ...(body.ownedMerch !== undefined ? { ownedMerch: body.ownedMerch as object } : {}),
      ...(typeof body.lang === 'string' && body.lang.trim() ? { lang: body.lang.trim() } : {}),
    };

    let user = null;
    if (cleanDeviceId) {
      const existingByDevice = await prisma.user.findUnique({ where: { deviceId: cleanDeviceId } });
      if (existingByDevice && !existingByDevice.email) {
        user = await prisma.user.update({
          where: { id: existingByDevice.id },
          data: {
            email,
            passwordHash,
            name,
            district,
            avatarId,
            ...guestData,
          },
        });
      }
    }

    if (!user) {
      user = await prisma.user.create({
        data: {
          email,
          passwordHash,
          name,
          district,
          avatarId,
          unlockedAvatars: ['sprout', 'leaf', 'drop', 'sun', 'bug', 'tree'],
          ...guestData,
        },
      });
    }

    return sendJson(res, 201, {
      ok: true,
      token: user.id,
      user: sanitizeUser(user),
    });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Registration failed' });
  }
}
