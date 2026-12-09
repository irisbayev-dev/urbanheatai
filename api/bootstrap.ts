import {
  applyCors,
  getQueryParam,
  prisma,
  resolveUser,
  sanitizeUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from './_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;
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
