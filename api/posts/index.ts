import {
  applyCors,
  getQueryParam,
  prisma,
  readJsonBody,
  resolveUser,
  sendJson,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;

  try {
    if (req.method === 'GET') {
      const userId = getQueryParam(req, 'userId').trim();
      const deviceId = getQueryParam(req, 'deviceId').trim();

      let viewerId: string | null = null;
      if (userId) {
        const u = await prisma.user.findUnique({ where: { id: userId }, select: { id: true } });
        viewerId = u?.id ?? null;
      } else if (deviceId) {
        const u = await prisma.user.findUnique({ where: { deviceId }, select: { id: true } });
        viewerId = u?.id ?? null;
      }

      const posts = await prisma.post.findMany({
        orderBy: { createdAt: 'desc' },
        take: 40,
        include: {
          comments: {
            orderBy: { createdAt: 'asc' },
            take: 50,
          },
          likes: viewerId
            ? {
                where: { userId: viewerId },
                select: { id: true },
              }
            : false,
        },
      });

      return sendJson(res, 200, {
        ok: true,
        posts: posts.map((p) => ({
          id: p.id,
          authorId: p.authorId,
          authorName: p.authorName,
          authorAvatar: p.authorAvatar,
          district: p.district,
          imageUrl: p.imageUrl,
          caption: p.caption,
          likesCount: p.likesCount,
          repostsCount: p.repostsCount,
          likedByMe: Array.isArray(p.likes) ? p.likes.length > 0 : false,
          createdAt: p.createdAt,
          comments: p.comments,
        })),
      });
    }

    if (req.method === 'POST') {
      const body = await readJsonBody<{
        userId?: string;
        deviceId?: string;
        authorName?: string;
        authorAvatar?: string;
        district?: number;
        imageUrl?: string | null;
        caption?: string;
      }>(req);

      const imageUrl = typeof body.imageUrl === 'string' ? body.imageUrl.trim() : '';
      const caption = (body.caption ?? '').trim().slice(0, 600);
      if (!caption) {
        return sendJson(res, 400, { error: 'caption is required' });
      }

      const user =
        body.userId || body.deviceId
          ? await resolveUser({ userId: body.userId, deviceId: body.deviceId })
          : null;

      const authorName = (body.authorName ?? user?.name ?? 'Guest').trim().slice(0, 80) || 'Guest';
      const authorAvatar = (body.authorAvatar ?? user?.avatarId ?? 'sprout').trim() || 'sprout';
      const district =
        typeof body.district === 'number'
          ? Math.max(0, Math.min(11, Math.round(body.district)))
          : user?.district ?? 0;

      const post = await prisma.post.create({
        data: {
          authorId: user?.id ?? null,
          authorName,
          authorAvatar,
          district,
          imageUrl,
          caption,
        },
        include: { comments: true },
      });

      return sendJson(res, 201, {
        ok: true,
        post: {
          ...post,
          likedByMe: false,
        },
      });
    }

    return sendJson(res, 405, { error: 'Method not allowed' });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Posts error' });
  }
}
