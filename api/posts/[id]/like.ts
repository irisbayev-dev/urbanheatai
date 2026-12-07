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

    const body = await readJsonBody<{ userId?: string; deviceId?: string; action?: string }>(req);
    const action = (getQueryParam(req, 'action') || body.action || '').trim();

    const post = await prisma.post.findUnique({ where: { id: postId } });
    if (!post) return sendJson(res, 404, { error: 'Post not found' });

    if (action === 'repost') {
      const updated = await prisma.post.update({
        where: { id: postId },
        data: { repostsCount: { increment: 1 } },
        select: { id: true, repostsCount: true },
      });
      return sendJson(res, 200, {
        ok: true,
        postId: updated.id,
        repostsCount: updated.repostsCount,
      });
    }

    const user = await resolveUser({ userId: body.userId, deviceId: body.deviceId });

    const existing = await prisma.postLike.findUnique({
      where: { postId_userId: { postId, userId: user.id } },
    });

    let liked = false;
    let likesCount = post.likesCount;

    if (existing) {
      await prisma.postLike.delete({ where: { id: existing.id } });
      likesCount = Math.max(0, post.likesCount - 1);
      await prisma.post.update({
        where: { id: postId },
        data: { likesCount },
      });
      liked = false;
    } else {
      await prisma.postLike.create({
        data: { postId, userId: user.id },
      });
      likesCount = post.likesCount + 1;
      await prisma.post.update({
        where: { id: postId },
        data: { likesCount },
      });
      liked = true;
    }

    return sendJson(res, 200, { ok: true, postId, liked, likesCount });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Like failed' });
  }
}
