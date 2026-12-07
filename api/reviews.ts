import {
  applyCors,
  ensureUserByDevice,
  prisma,
  readJsonBody,
  sendJson,
  type ApiReq,
  type ApiRes,
} from './_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    if (req.method === 'GET') {
      const reviews = await prisma.review.findMany({ orderBy: { createdAt: 'desc' }, take: 40 });
      return sendJson(res, 200, { ok: true, reviews });
    }
    if (req.method !== 'POST') {
      return sendJson(res, 405, { error: 'Method not allowed' });
    }

    const body = await readJsonBody<{ deviceId?: string; userName?: string; rating?: number; text?: string }>(req);
    const rating = Math.max(1, Math.min(5, Math.round(body.rating ?? 5)));
    const text = (body.text ?? '').trim().slice(0, 600);
    const user = body.deviceId ? await ensureUserByDevice(body.deviceId) : null;

    const review = await prisma.review.create({
      data: {
        userId: user?.id ?? null,
        userName: (body.userName ?? user?.name ?? 'Guest').trim().slice(0, 80),
        rating,
        text,
      },
    });
    return sendJson(res, 201, { ok: true, review });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Review error' });
  }
}
