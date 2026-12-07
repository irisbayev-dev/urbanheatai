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
  if (req.method !== 'POST') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const postId = getQueryParam(req, 'id');
    if (!postId) return sendJson(res, 400, { error: 'post id is required' });

    const body = await readJsonBody<{
      userId?: string;
      deviceId?: string;
      authorName?: string;
      authorAvatar?: string;
      text?: string;
    }>(req);

    const text = (body.text ?? '').trim().slice(0, 400);
    if (!text) return sendJson(res, 400, { error: 'text is required' });

    const post = await prisma.post.findUnique({ where: { id: postId }, select: { id: true } });
    if (!post) return sendJson(res, 404, { error: 'Post not found' });

    const user =
      body.userId || body.deviceId
        ? await resolveUser({ userId: body.userId, deviceId: body.deviceId })
        : null;
    const authorName = (body.authorName ?? user?.name ?? 'Guest').trim().slice(0, 80) || 'Guest';
    const authorAvatar = (body.authorAvatar ?? user?.avatarId ?? 'sprout').trim() || 'sprout';

    const comment = await prisma.postComment.create({
      data: {
        postId,
        authorName,
        authorAvatar,
        text,
      },
    });

    return sendJson(res, 201, { ok: true, comment });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Comment failed' });
  }
}
