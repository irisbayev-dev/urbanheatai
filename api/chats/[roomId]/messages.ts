import {
  applyCors,
  getQueryParam,
  prisma,
  readJsonBody,
  resolveUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../../_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    const roomId = getQueryParam(req, 'roomId');
    if (!roomId) return sendJson(res, 400, { error: 'roomId is required' });

    if (req.method === 'GET') {
      const afterRaw = getQueryParam(req, 'after');
      const afterDate = afterRaw ? new Date(Number(afterRaw) || afterRaw) : null;

      const messages = await prisma.chatMessage.findMany({
        where: {
          roomId,
          ...(afterDate && !Number.isNaN(afterDate.getTime())
            ? { createdAt: { gt: afterDate } }
            : {}),
        },
        include: {
          sender: {
            select: { id: true, deviceId: true, avatarId: true, name: true },
          },
        },
        orderBy: { createdAt: 'asc' },
        take: 100,
      });

      return sendJson(res, 200, {
        ok: true,
        roomId,
        messages: messages.map((m) => ({
          id: m.id,
          roomId: m.roomId,
          senderId: m.senderId,
          senderDeviceId: m.sender?.deviceId ?? null,
          senderAvatar: m.sender?.avatarId ?? 'sprout',
          senderName: m.senderName,
          text: m.text,
          createdAt: m.createdAt,
        })),
      });
    }

    if (req.method === 'POST') {
      const body = await readJsonBody<{
        userId?: string;
        deviceId?: string;
        senderName?: string;
        text?: string;
        title?: string;
      }>(req);
      const text = (body.text ?? '').trim().slice(0, 500);
      if (!text) return sendJson(res, 400, { error: 'text is required' });

      const user =
        body.userId || body.deviceId
          ? await resolveUser({ userId: body.userId, deviceId: body.deviceId })
          : null;
      const senderName = (body.senderName ?? user?.name ?? 'Guest').trim().slice(0, 80);

      await prisma.chatRoom.upsert({
        where: { id: roomId },
        update: {},
        create: {
          id: roomId,
          title: body.title || roomId,
          type: roomId.startsWith('dm_') ? 'dm' : 'group',
          avatarId: roomId.startsWith('dm_') ? 'leaf' : 'tree',
        },
      });

      const message = await prisma.chatMessage.create({
        data: {
          roomId,
          senderId: user?.id ?? null,
          senderName,
          text,
        },
      });

      return sendJson(res, 201, {
        ok: true,
        message: {
          id: message.id,
          roomId: message.roomId,
          senderId: message.senderId,
          senderDeviceId: user?.deviceId ?? null,
          senderAvatar: user?.avatarId ?? 'sprout',
          senderName: message.senderName,
          text: message.text,
          createdAt: message.createdAt,
        },
      });
    }

    return sendJson(res, 405, { error: 'Method not allowed' });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Chat error' });
  }
}
