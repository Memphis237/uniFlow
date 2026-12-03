const http = require('http');
const https = require('https');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { WebSocketServer } = require('ws');

const env = {};
for (const line of fs
  .readFileSync(path.join(__dirname, '..', '.env'), 'utf8')
  .split(/\r?\n/)) {
  const match = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
  if (match && !match[1].startsWith('#'))
    env[match[1]] = match[2].replace(/^['"]|['"]$/g, '');
}
const jwtSecret = env.JWT_SECRET || '';
if (jwtSecret.length < 32)
  throw new Error('Set JWT_SECRET in .env before starting the chat server.');
const ticketKey = crypto
  .createHmac('sha256', jwtSecret)
  .update('uniflow-ws-ticket')
  .digest('hex');
const internalKey = crypto
  .createHmac('sha256', jwtSecret)
  .update('uniflow-ws-internal')
  .digest('hex');
const clients = new Set();
const internalPort = Number(env.WS_INTERNAL_PORT || 8082);
const handlePublish = (req, res) => {
  if (
    req.method !== 'POST' ||
    req.url !== '/publish' ||
    req.headers['x-uniflow-key'] !== internalKey
  ) {
    res.writeHead(404);
    res.end();
    return;
  }
  let body = '';
  req.on('data', (chunk) => {
    body += chunk;
    if (body.length > 65536) req.destroy();
  });
  req.on('end', () => {
    try {
      const event = JSON.parse(body);
      const recipients = new Set((event.recipients || []).map(Number));
      const conversations = new Set(
        (event.conversations || [event.conversation]).map(Number),
      );
      const onlineUsers = new Set();
      for (const client of clients) {
        if (client.readyState !== 1) continue;
        const sharedConversation = [...conversations].find((id) =>
          client.conversations.includes(id),
        );
        if (
          event.type === 'unread' &&
          recipients.has(client.userId)
        ) {
          client.send(
            JSON.stringify({
              type: 'unread',
              conversation: event.conversation,
              ...(event.unreadCounts?.[client.userId] || {}),
            }),
          );
        } else if (
          sharedConversation !== undefined &&
          event.type !== 'unread'
        ) {
          if (event.type === 'message' && recipients.has(client.userId))
            onlineUsers.add(client.userId);
          client.send(
            JSON.stringify({ ...event, conversation: sharedConversation }),
          );
        }
        if (
          ['message', 'read'].includes(event.type) &&
          recipients.has(client.userId)
        )
          client.send(
            JSON.stringify({
              type: 'unread',
              conversation: event.conversation,
              ...(event.unreadCounts?.[client.userId] || {}),
            }),
          );
      }
      res.writeHead(200, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ onlineUsers: [...onlineUsers] }));
    } catch {
      res.writeHead(400);
      res.end();
    }
  });
};
const publishServer = http.createServer(handlePublish);
const wss = new WebSocketServer({ noServer: true, maxPayload: 4096 });
const keyPath = env.WS_TLS_KEY_PATH;
const certPath = env.WS_TLS_CERT_PATH;
if (!keyPath || !certPath)
  throw new Error('Set WS_TLS_KEY_PATH and WS_TLS_CERT_PATH to enable WSS.');
const server = https.createServer(
  {
    key: fs.readFileSync(path.resolve(__dirname, '..', keyPath)),
    cert: fs.readFileSync(path.resolve(__dirname, '..', certPath)),
  },
  (_req, res) => {
    res.writeHead(404);
    res.end();
  },
);
function sendPresence(userId, conversation, online, recipient) {
  const payload = JSON.stringify({
    type: 'presence',
    conversation,
    userId,
    online,
  });
  for (const client of clients) {
    if (
      client.readyState === 1 &&
      client.userId !== userId &&
      client.conversations.includes(conversation) &&
      (!recipient || client === recipient)
    )
      client.send(payload);
  }
}
server.on('upgrade', (req, socket, head) => {
  try {
    const ticket =
      new URL(req.url, 'http://localhost').searchParams.get('ticket') || '';
    const [payload, signature] = ticket.split('.');
    const expected = crypto
      .createHmac('sha256', ticketKey)
      .update(payload || '')
      .digest('hex');
    if (
      !payload ||
      !signature ||
      !crypto.timingSafeEqual(Buffer.from(signature), Buffer.from(expected))
    )
      throw new Error('Invalid ticket');
    const claims = JSON.parse(
      Buffer.from(payload, 'base64url').toString('utf8'),
    );
    if (!claims.user || claims.exp <= Date.now() / 1000)
      throw new Error('Expired ticket');
    wss.handleUpgrade(req, socket, head, (ws) => {
      ws.userId = Number(claims.user);
      ws.conversation = Number(claims.conversation || 0);
      ws.conversations = Array.isArray(claims.conversations)
        ? claims.conversations.map(Number)
        : [];
      if (ws.conversation > 0 && !ws.conversations.includes(ws.conversation))
        ws.conversations.push(ws.conversation);
      const alreadyOnline = [...clients].some(
        (client) => client.userId === ws.userId && client.readyState === 1,
      );
      clients.add(ws);
      for (const peer of clients) {
        if (peer === ws || peer.readyState !== 1) continue;
        for (const conversation of ws.conversations) {
          if (peer.conversations.includes(conversation))
            sendPresence(peer.userId, conversation, true, ws);
        }
      }
      if (!alreadyOnline) {
        for (const conversation of ws.conversations)
          sendPresence(ws.userId, conversation, true);
      }
      ws.isAlive = true;
      ws.on('pong', () => {
        ws.isAlive = true;
      });
      let disconnected = false;
      const disconnect = () => {
        if (disconnected) return;
        disconnected = true;
        clients.delete(ws);
        const stillOnline = [...clients].some(
          (client) => client.userId === ws.userId && client.readyState === 1,
        );
        if (!stillOnline) {
          for (const conversation of ws.conversations)
            sendPresence(ws.userId, conversation, false);
        }
      };
      ws.on('close', disconnect);
      ws.on('error', disconnect);
      ws.on('message', (raw) => {
        if (ws.conversation <= 0) return;
        try {
          const message = JSON.parse(raw.toString());
          if (message.type !== 'typing') return;
          const event = JSON.stringify({
            type: 'typing',
            conversation: ws.conversation,
            userId: ws.userId,
            active: Boolean(message.active),
          });
          for (const client of clients) {
            if (
              client !== ws &&
              client.readyState === 1 &&
              client.conversation === ws.conversation
            )
              client.send(event);
          }
        } catch {}
      });
      ws.send(JSON.stringify({ type: 'connected' }));
    });
  } catch {
    socket.destroy();
  }
});
const heartbeat = setInterval(() => {
  for (const client of wss.clients) {
    if (client.isAlive === false) {
      client.terminate();
      continue;
    }
    client.isAlive = false;
    client.ping();
  }
}, 30000);
server.on('close', () => clearInterval(heartbeat));
publishServer.listen(internalPort, '127.0.0.1');
server.listen(Number(env.WS_PORT || 8081), env.WS_HOST || '0.0.0.0', () =>
  console.log(
    `UniFlow secure chat WebSocket listening on ${env.WS_HOST || '0.0.0.0'}:${env.WS_PORT || 8081}`,
  ),
);
