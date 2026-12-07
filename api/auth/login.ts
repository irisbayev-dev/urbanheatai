import {
  applyCors,
  prisma,
  readJsonBody,
  sanitizeUser,
  sendJson,
  verifyPassword,
  type ApiReq,
  type ApiRes,
} from '../_lib/prisma';

interface LoginPayload {
  email?: string;
  password?: string;
}

export default async function handler(req: ApiReq, res: ApiRes) {
  if (applyCors(req, res)) return;
  if (req.method !== 'POST') {
    return sendJson(res, 405, { error: 'Method not allowed' });
  }

  try {
    const body = await readJsonBody<LoginPayload>(req);
    const email = (body.email ?? '').trim().toLowerCase();
    const password = body.password ?? '';

    if (!email || !password) {
      return sendJson(res, 400, { error: 'Email and password are required' });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user || !user.passwordHash || !verifyPassword(password, user.passwordHash)) {
      return sendJson(res, 401, { error: 'Invalid email or password' });
    }

    return sendJson(res, 200, {
      ok: true,
      token: user.id,
      user: sanitizeUser(user),
    });
  } catch (err) {
    return sendJson(res, 500, { error: err instanceof Error ? err.message : 'Login failed' });
  }
}
