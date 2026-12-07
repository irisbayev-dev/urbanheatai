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
    const body = await readJsonBody<{ deviceId?: string; leave?: boolean }>(req);
    const deviceId = (body.deviceId ?? '').trim();
    if (!id || !deviceId) {
      return sendJson(res, 400, { error: 'territory id and deviceId are required' });
    }

    const user = await ensureUserByDevice(deviceId);

    const result = await prisma.$transaction(async (tx) => {
      const territory = await tx.territory.findUnique({ where: { id } });
      if (!territory) throw new Error('Territory not found');

      const existing = await tx.territoryMember.findUnique({
        where: { territoryId_userId: { territoryId: id, userId: user.id } },
      });

      let joined = false;
      if (existing || body.leave === true) {
        if (existing) {
          await tx.territoryMember.delete({ where: { id: existing.id } });
          await tx.territory.update({
            where: { id },
            data: { membersCount: Math.max(0, territory.membersCount - 1) },
          });
        }
        joined = false;
      } else {
        await tx.territoryMember.create({ data: { territoryId: id, userId: user.id } });
        await tx.territory.update({
          where: { id },
          data: { membersCount: territory.membersCount + 1 },
        });
        await tx.chatRoom.upsert({
          where: { id: `org_${id}` },
          update: {},
          create: {
            id: `org_${id}`,
            title: territory.name as object,
            type: 'org',
            avatarId: 'sun',
            territoryId: id,
          },
        });
        joined = true;
      }

      const updated = await tx.territory.findUnique({ where: { id } });
      return { territory: updated, joined };
    });

    return sendJson(res, 200, { ok: true, ...result });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Failed to join territory' });
  }
}
