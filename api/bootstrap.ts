import {
  applyCors,
  ensureUserByDevice,
  getQueryParam,
  prisma,
  readJsonBody,
  resolveUser,
  sanitizeUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from './_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  if (req.method === 'POST') {
    try {
      const action = getQueryParam(req, 'action');
      if (action === 'createTerritory') {
        const body = await readJsonBody<{
          deviceId?: string;
          name?: string | string[];
          type?: string;
          district?: number;
          lat?: number | null;
          lng?: number | null;
          polygonGeoJson?: unknown;
          areaSqm?: number | null;
        }>(req);
        const rawName = Array.isArray(body.name)
          ? body.name.map((s) => String(s ?? '').trim()).filter(Boolean)
          : [String(body.name ?? '').trim()].filter(Boolean);
        if (!rawName.length) return sendJson(res, 400, { error: 'Territory name is required' });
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
              data: { id: `org_${created.id}`, title: nameArr, type: 'org', avatarId: 'sun', territoryId: created.id },
            });
          }
          return created;
        });
        return sendJson(res, 201, { ok: true, territory });
      }
      if (action === 'createEvent') {
        const body = await readJsonBody<{
          title?: string | string[];
          district?: number;
          date?: string;
          maxSpots?: number;
          rewardDrops?: number;
        }>(req);
        const rawTitle = Array.isArray(body.title)
          ? body.title.map((s) => String(s ?? '').trim()).filter(Boolean)
          : [String(body.title ?? '').trim()].filter(Boolean);
        const date = String(body.date ?? '').trim();
        if (!rawTitle.length || !date) return sendJson(res, 400, { error: 'Event title and date are required' });
        const titleArr = rawTitle.length === 3 ? rawTitle : [rawTitle[0], rawTitle[0], rawTitle[0]];
        const district = typeof body.district === 'number' ? Math.max(0, Math.min(11, Math.round(body.district))) : 0;
        const maxSpots = Math.max(2, Math.min(500, Math.round(Number(body.maxSpots) || 10)));
        const rewardDrops = Math.max(5, Math.min(100, Math.round(Number(body.rewardDrops) || 30)));
        const id = 'ev_' + Date.now() + '_' + Math.random().toString(36).slice(2, 6);
        const event = await prisma.volunteerEvent.create({
          data: { id, title: titleArr, district, date, maxSpots, currentSpots: 0, rewardDrops },
        });
        return sendJson(res, 201, { ok: true, event });
      }
      return sendJson(res, 400, { error: 'Unknown action' });
    } catch (err) {
      return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Server error' });
    }
  }

  if (req.method !== 'GET') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const publicOnly = getQueryParam(req, 'public') === '1';
    const userId = getQueryParam(req, 'userId');
    const deviceId = getQueryParam(req, 'deviceId') || 'guest_default';

    const [usersCount, userTreeAgg, plotAgg, postsCount, territories, events, leaderboard, reviews] =
      await Promise.all([
        prisma.user.count(),
        prisma.user.aggregate({ _sum: { treesCount: true } }),
        prisma.plot.aggregate({ _avg: { ndviValue: true }, _count: { id: true, ndviValue: true } }),
        prisma.post.count(),
        prisma.territory.findMany({ orderBy: { points: 'desc' } }),
        prisma.volunteerEvent.findMany({ orderBy: { date: 'asc' } }),
        prisma.user.findMany({
          orderBy: { treesCount: 'desc' },
          take: 100,
          select: {
            id: true,
            deviceId: true,
            name: true,
            district: true,
            treesCount: true,
            avatarId: true,
            drops: true,
            territoryMembers: { select: { territoryId: true } },
          },
        }),
        prisma.review.findMany({ orderBy: { createdAt: 'desc' }, take: 30 }),
      ]);

    const territoryTrees = territories.reduce((acc, t) => acc + t.treesCount, 0);
    const territoryMembers = territories.reduce((acc, t) => acc + t.membersCount, 0);
    const stats = {
      treesPlanted: (userTreeAgg._sum.treesCount ?? 0) + territoryTrees,
      participants: usersCount + territoryMembers,
      usersCount,
      territoryMembers,
      districtsCount: 12,
      avgNdvi: plotAgg._avg.ndviValue != null ? Number(plotAgg._avg.ndviValue.toFixed(1)) : 0,
      ndviSamples: plotAgg._count.ndviValue,
      plotsCount: plotAgg._count.id,
      postsCount,
      territoriesCount: territories.length,
      eventsCount: events.length,
    };

    if (publicOnly) {
      return sendJson(res, 200, {
        ok: true,
        stats,
        territories,
        events,
        leaderboard,
        reviews,
      });
    }

    const user = await resolveUser({ userId, deviceId });
    const [plots, memberships, participations, chatRooms] = await Promise.all([
      prisma.plot.findMany({
        where: { userId: user.id },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      prisma.territoryMember.findMany({ where: { userId: user.id } }),
      prisma.eventParticipant.findMany({ where: { userId: user.id } }),
      prisma.chatRoom.findMany({
        include: {
          messages: {
            include: {
              sender: { select: { id: true, deviceId: true, avatarId: true } },
            },
            orderBy: { createdAt: 'asc' },
            take: 80,
          },
        },
      }),
    ]);

    const joinedTerritoryIds = new Set(memberships.map((m) => m.territoryId));
    const eventPartById = new Map(participations.map((p) => [p.eventId, p]));

    return sendJson(res, 200, {
      ok: true,
      stats,
      user: sanitizeUser(user),
      plots,
      territories: territories.map((t) => ({
        ...t,
        joined: joinedTerritoryIds.has(t.id),
      })),
      events: events.map((e) => {
        const part = eventPartById.get(e.id);
        return {
          ...e,
          joined: !!part,
          checkedIn: part?.checkedIn ?? false,
        };
      }),
      leaderboard,
      chats: chatRooms.map((r) => ({
        ...r,
        messages: r.messages.map((m) => ({
          id: m.id,
          roomId: m.roomId,
          senderId: m.senderId,
          senderDeviceId: m.sender?.deviceId ?? null,
          senderAvatar: m.sender?.avatarId ?? 'sprout',
          senderName: m.senderName,
          text: m.text,
          createdAt: m.createdAt,
        })),
      })),
      reviews,
    });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Server error' });
  }
}
