import {
  applyCors,
  ensureUserByDevice,
  getQueryParam,
  prisma,
  readJsonBody,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../../_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;
  if (req.method !== 'POST') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const id = getQueryParam(req, 'id');
    const body = await readJsonBody<{ deviceId?: string; leave?: boolean; checkIn?: boolean }>(req);
    const deviceId = (body.deviceId ?? '').trim();
    if (!id || !deviceId) {
      return sendJson(res, 400, { error: 'event id and deviceId are required' });
    }

    const user = await ensureUserByDevice(deviceId);

    const result = await prisma.$transaction(async (tx) => {
      const event = await tx.volunteerEvent.findUnique({ where: { id } });
      if (!event) throw new Error('Event not found');

      const existing = await tx.eventParticipant.findUnique({
        where: { eventId_userId: { eventId: id, userId: user.id } },
      });

      if (body.checkIn) {
        if (!existing) {
          await tx.eventParticipant.create({
            data: { eventId: id, userId: user.id, checkedIn: true },
          });
          await tx.volunteerEvent.update({
            where: { id },
            data: { currentSpots: Math.min(event.maxSpots, event.currentSpots + 1) },
          });
        } else if (!existing.checkedIn) {
          await tx.eventParticipant.update({
            where: { id: existing.id },
            data: { checkedIn: true },
          });
        }
        if (!existing?.checkedIn) {
          await tx.user.update({
            where: { id: user.id },
            data: { drops: user.drops + event.rewardDrops },
          });
        }
        const updated = await tx.volunteerEvent.findUnique({ where: { id } });
        return { event: updated, joined: true, checkedIn: true };
      }

      let joined = false;
      if (existing || body.leave === true) {
        if (existing) {
          await tx.eventParticipant.delete({ where: { id: existing.id } });
          await tx.volunteerEvent.update({
            where: { id },
            data: { currentSpots: Math.max(0, event.currentSpots - 1) },
          });
        }
        joined = false;
      } else {
        if (event.currentSpots >= event.maxSpots) {
          throw new Error('Event is full');
        }
        await tx.eventParticipant.create({ data: { eventId: id, userId: user.id } });
        await tx.volunteerEvent.update({
          where: { id },
          data: { currentSpots: event.currentSpots + 1 },
        });
        await tx.chatRoom.upsert({
          where: { id: `ev_${id}` },
          update: {},
          create: {
            id: `ev_${id}`,
            title: event.title as object,
            type: 'event',
            avatarId: 'drop',
          },
        });
        joined = true;
      }

      const updated = await tx.volunteerEvent.findUnique({ where: { id } });
      return { event: updated, joined, checkedIn: existing?.checkedIn ?? false };
    });

    return sendJson(res, 200, { ok: true, ...result });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Failed to update event participation' });
  }
}
