import {
  applyCors,
  ensureUserByDevice,
  prisma,
  readJsonBody,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

interface CreateTerritoryBody {
  deviceId?: string;
  name?: string | string[];
  type?: string;
  district?: number;
  lat?: number | null;
  lng?: number | null;
  polygonGeoJson?: unknown;
  areaSqm?: number | null;
}

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    if (req.method === 'GET') {
      const territories = await prisma.territory.findMany({ orderBy: { points: 'desc' } });
      return sendJson(res, 200, { ok: true, territories });
    }

    if (req.method !== 'POST') {
      return sendJson(res, 405, { error: 'Method not allowed' });
    }

    const body = await readJsonBody<CreateTerritoryBody>(req);
    const rawName = Array.isArray(body.name)
      ? body.name.map((s) => String(s ?? '').trim()).filter(Boolean)
      : [String(body.name ?? '').trim()].filter(Boolean);
    if (!rawName.length) {
      return sendJson(res, 400, { error: 'Territory name is required' });
    }

    const nameArr = rawName.length === 3 ? rawName : [rawName[0], rawName[0], rawName[0]];
    const allowedTypes = new Set(['school', 'company', 'mahalla', 'ngo']);
    const type = allowedTypes.has(String(body.type)) ? String(body.type) : 'school';
    const district = typeof body.district === 'number' ? Math.max(0, Math.min(11, Math.round(body.district))) : 0;
    const id = 'org_' + Date.now() + '_' + Math.random().toString(36).slice(2, 6);

    const user = body.deviceId ? await ensureUserByDevice(body.deviceId.trim()) : null;

    const territory = await prisma.$transaction(async (tx) => {
      const created = await tx.territory.create({
        data: {
          id,
          name: nameArr,
          type,
          district,
          points: 0,
          treesCount: 0,
          membersCount: user ? 1 : 0,
          lat: typeof body.lat === 'number' ? body.lat : null,
          lng: typeof body.lng === 'number' ? body.lng : null,
          polygonGeoJson: body.polygonGeoJson !== undefined ? (body.polygonGeoJson as object) : undefined,
          areaSqm: typeof body.areaSqm === 'number' ? Math.max(0, body.areaSqm) : null,
        },
      });
      if (user) {
        await tx.territoryMember.create({ data: { territoryId: created.id, userId: user.id } });
        await tx.chatRoom.create({
          data: {
            id: `org_${created.id}`,
            title: nameArr,
            type: 'org',
            avatarId: 'sun',
            territoryId: created.id,
          },
        });
      }
      return created;
    });

    return sendJson(res, 201, { ok: true, territory });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Failed to create territory' });
  }
}
