import {
  applyCors,
  prisma,
  readJsonBody,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

interface CreateEventBody {
  title?: string | string[];
  district?: number;
  date?: string;
  maxSpots?: number;
  rewardDrops?: number;
}

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    if (req.method === 'GET') {
      const events = await prisma.volunteerEvent.findMany({ orderBy: { date: 'asc' } });
      return sendJson(res, 200, { ok: true, events });
    }

    if (req.method !== 'POST') {
      return sendJson(res, 405, { error: 'Method not allowed' });
    }

    const body = await readJsonBody<CreateEventBody>(req);
    const rawTitle = Array.isArray(body.title)
      ? body.title.map((s) => String(s ?? '').trim()).filter(Boolean)
      : [String(body.title ?? '').trim()].filter(Boolean);
    const date = String(body.date ?? '').trim();
    if (!rawTitle.length || !date) {
      return sendJson(res, 400, { error: 'Event title and date are required' });
    }

    const titleArr = rawTitle.length === 3 ? rawTitle : [rawTitle[0], rawTitle[0], rawTitle[0]];
    const district = typeof body.district === 'number' ? Math.max(0, Math.min(11, Math.round(body.district))) : 0;
    const maxSpots = Math.max(2, Math.min(500, Math.round(Number(body.maxSpots) || 10)));
    const rewardDrops = Math.max(5, Math.min(100, Math.round(Number(body.rewardDrops) || 30)));
    const id = 'ev_' + Date.now() + '_' + Math.random().toString(36).slice(2, 6);

    const event = await prisma.volunteerEvent.create({
      data: {
        id,
        title: titleArr,
        district,
        date,
        maxSpots,
        currentSpots: 0,
        rewardDrops,
      },
    });

    return sendJson(res, 201, { ok: true, event });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Failed to create event' });
  }
}
