import {
  applyCors,
  ensureUserByDevice,
  getQueryParam,
  prisma,
  readJsonBody,
  sendJson,
  type ApiReq,
  type ApiRes,
} from './_lib/prisma';

interface PlotPayload {
  deviceId?: string;
  title?: string;
  district?: number;
  lat?: number;
  lng?: number;
  polygonGeoJson?: unknown;
  areaSqm?: number;
  ndviValue?: number | null;
  temperatureC?: number | null;
  stage?: number;
  health?: number;
  photoUrl?: string;
}

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    if (req.method === 'GET') {
      const deviceId = getQueryParam(req, 'deviceId');
      if (!deviceId) return sendJson(res, 400, { error: 'deviceId is required' });
      const user = await ensureUserByDevice(deviceId);
      const plots = await prisma.plot.findMany({
        where: { userId: user.id },
        orderBy: { createdAt: 'desc' },
        take: 50,
      });
      return sendJson(res, 200, { ok: true, plots });
    }

    if (req.method !== 'POST') {
      return sendJson(res, 405, { error: 'Method not allowed' });
    }

    const body = await readJsonBody<PlotPayload>(req);
    const deviceId = (body.deviceId ?? '').trim();
    if (!deviceId) return sendJson(res, 400, { error: 'deviceId is required' });
    if (typeof body.lat !== 'number' || typeof body.lng !== 'number') {
      return sendJson(res, 400, { error: 'lat and lng are required' });
    }

    const user = await ensureUserByDevice(deviceId);
    const plot = await prisma.plot.create({
      data: {
        userId: user.id,
        title: body.title?.slice(0, 120) ?? null,
        district: typeof body.district === 'number' ? body.district : user.district,
        lat: body.lat,
        lng: body.lng,
        polygonGeoJson: body.polygonGeoJson !== undefined ? (body.polygonGeoJson as object) : undefined,
        areaSqm: typeof body.areaSqm === 'number' ? Math.max(0, body.areaSqm) : 0,
        ndviValue: typeof body.ndviValue === 'number' ? body.ndviValue : null,
        temperatureC: typeof body.temperatureC === 'number' ? body.temperatureC : null,
        stage: typeof body.stage === 'number' ? body.stage : 0,
        health: typeof body.health === 'number' ? body.health : 90,
        photoUrl: body.photoUrl ?? null,
      },
    });

    return sendJson(res, 201, { ok: true, plot });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Failed to save plot' });
  }
}
