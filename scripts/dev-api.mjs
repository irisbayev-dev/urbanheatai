import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const wwwDir = path.join(rootDir, 'www');
const port = Number(process.env.PORT || 3000);

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
};

const { default: bootstrapHandler } = await import('../api/bootstrap.ts');
const { default: userSyncHandler } = await import('../api/user/sync.ts');
const { default: plotsHandler } = await import('../api/plots.ts');
const { default: territoriesHandler } = await import('../api/territories/index.ts');
const { default: terrJoinHandler } = await import('../api/territories/[id]/join.ts');
const { default: eventsHandler } = await import('../api/events/index.ts');
const { default: evJoinHandler } = await import('../api/events/[id]/join.ts');
const { default: chatMessagesHandler } = await import('../api/chats/[roomId]/messages.ts');
const { default: reviewsHandler } = await import('../api/reviews.ts');
const { default: postsHandler } = await import('../api/posts/index.ts');
const { default: postLikeHandler } = await import('../api/posts/[id]/like.ts');
const { default: postCommentsHandler } = await import('../api/posts/[id]/comments.ts');
const { default: loginHandler } = await import('../api/auth/login.ts');
const { default: registerHandler } = await import('../api/auth/register.ts');

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://localhost:${port}`);
  const p = url.pathname;
  req.query = Object.fromEntries(url.searchParams.entries());

  try {
    if (p === '/api/bootstrap') return await bootstrapHandler(req, res);
    if (p === '/api/user/sync') return await userSyncHandler(req, res);
    if (p === '/api/plots') return await plotsHandler(req, res);
    if (p === '/api/reviews') return await reviewsHandler(req, res);
    if (p === '/api/territories') return await territoriesHandler(req, res);
    if (p === '/api/events') return await eventsHandler(req, res);
    if (p === '/api/posts') return await postsHandler(req, res);
    if (p === '/api/auth/login') return await loginHandler(req, res);
    if (p === '/api/auth/register') return await registerHandler(req, res);

    const postLikeMatch = p.match(/^\/api\/posts\/([^/]+)\/like$/);
    if (postLikeMatch) {
      req.query.id = decodeURIComponent(postLikeMatch[1]);
      return await postLikeHandler(req, res);
    }

    const postCmtMatch = p.match(/^\/api\/posts\/([^/]+)\/comments$/);
    if (postCmtMatch) {
      req.query.id = decodeURIComponent(postCmtMatch[1]);
      return await postCommentsHandler(req, res);
    }

    const terrMatch = p.match(/^\/api\/territories\/([^/]+)\/join$/);
    if (terrMatch) {
      req.query.id = decodeURIComponent(terrMatch[1]);
      return await terrJoinHandler(req, res);
    }

    const evMatch = p.match(/^\/api\/events\/([^/]+)\/join$/);
    if (evMatch) {
      req.query.id = decodeURIComponent(evMatch[1]);
      return await evJoinHandler(req, res);
    }

    const chatMatch = p.match(/^\/api\/chats\/([^/]+)\/messages$/);
    if (chatMatch) {
      req.query.roomId = decodeURIComponent(chatMatch[1]);
      return await chatMessagesHandler(req, res);
    }

    if (p.startsWith('/api/')) {
      res.statusCode = 404;
      res.setHeader('Content-Type', 'application/json');
      return res.end(JSON.stringify({ error: 'Not found' }));
    }

    // Serve static files from www/
    let filePath = path.join(wwwDir, p === '/' ? 'index.html' : p);
    if (!filePath.startsWith(wwwDir) || !fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
      filePath = path.join(wwwDir, 'index.html');
    }
    const ext = path.extname(filePath).toLowerCase();
    res.setHeader('Content-Type', MIME[ext] || 'application/octet-stream');
    fs.createReadStream(filePath).pipe(res);
  } catch (err) {
    res.statusCode = 500;
    res.setHeader('Content-Type', 'application/json');
    res.end(JSON.stringify({ error: err instanceof Error ? err.message : 'Internal error' }));
  }
});

server.listen(port, () => {
  console.log(`UrbanHeatAI Web + API dev server running on http://localhost:${port}`);
});
