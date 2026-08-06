const { WebSocketServer } = require('ws');
const http = require('http');

// ============================================================
// ORBIFON REALTIME WORKSPACE SERVER v2.0
// ============================================================
// Features:
// - Room-based collaborative editing (Notepad)
// - DM message broadcasting
// - Online presence tracking
// - Clean disconnect handling
// - Health check & room listing endpoints
// ============================================================

const PORT = process.env.PORT || 8080;

// State management
const rooms = new Map();       // Map<roomId, Set<clientWs>>
const clientRooms = new Map(); // Map<clientWs, roomId>
const clientMeta = new Map();  // Map<clientWs, { userId, username }>
const presence = new Map();    // Map<roomId, Map<userId, { username, lastSeen }>>

const server = http.createServer((req, res) => {
  // Health check endpoint
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({
      status: 'healthy',
      rooms: rooms.size,
      connectedClients: clientRooms.size,
      uptime: process.uptime(),
      version: '2.0',
    }));
    return;
  }

  // List active rooms
  if (req.url === '/rooms') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    const roomList = [];
    for (const [roomId, clients] of rooms) {
      const users = presence.get(roomId) ? Array.from(presence.get(roomId).values()) : [];
      roomList.push({ id: roomId, users: clients.size, user_details: users });
    }
    res.end(JSON.stringify({ rooms: roomList }));
    return;
  }

  res.writeHead(404);
  res.end('Not Found');
});

const wss = new WebSocketServer({ server });

wss.on('connection', (ws, req) => {
  const id = Math.random().toString(36).substr(2, 9);
  console.log(`[+] Client connected: ${id}`);

  ws.on('message', (rawData) => {
    try {
      const message = JSON.parse(rawData.toString());
      handleMessage(ws, id, message);
    } catch (e) {
      // Try to handle as raw Yjs update (for notepad)
      broadcastToAllExcept(ws, rawData, id);
    }
  });

  ws.on('close', () => {
    console.log(`[-] Client disconnected: ${id}`);
    cleanupClient(ws, id);
  });

  ws.on('error', (error) => {
    console.error(`[!] Client error ${id}:`, error.message);
    cleanupClient(ws, id);
  });

  // Send welcome
  ws.send(JSON.stringify({
    type: 'welcome',
    clientId: id,
    serverTime: Date.now(),
  }));
});

function handleMessage(ws, id, message) {
  switch (message.type) {
    case 'join': {
      const { room_id, user_id, username } = message;
      if (!room_id) {
        ws.send(JSON.stringify({ type: 'error', message: 'room_id is required' }));
        return;
      }
      handleJoin(ws, id, room_id, user_id, username);
      break;
    }
    case 'leave': {
      const room = clientRooms.get(ws);
      if (room) handleLeave(ws, id, room);
      break;
    }
    case 'cursor_update': {
      const room = clientRooms.get(ws);
      if (room) {
        const meta = clientMeta.get(ws);
        broadcastToRoom(room, JSON.stringify({
          type: 'cursor_update',
          clientId: id,
          userId: meta?.userId,
          username: meta?.username,
          position: message.position,
        }), ws);
      }
      break;
    }
    case 'text_update': {
      const room = clientRooms.get(ws);
      if (room) {
        const meta = clientMeta.get(ws);
        broadcastToRoom(room, JSON.stringify({
          type: 'text_update',
          clientId: id,
          userId: meta?.userId,
          username: meta?.username,
          content: message.content,
          timestamp: Date.now(),
        }), ws);
      }
      break;
    }
    case 'dm_message': {
      if (message.conversation_id && message.content) {
        const meta = clientMeta.get(ws);
        broadcastToAll(JSON.stringify({
          type: 'dm_message',
          conversation_id: message.conversation_id,
          sender_id: meta?.userId,
          username: meta?.username,
          content: message.content,
          timestamp: Date.now(),
        }));
      }
      break;
    }
    case 'typing': {
      const room = clientRooms.get(ws);
      if (room) {
        const meta = clientMeta.get(ws);
        broadcastToRoom(room, JSON.stringify({
          type: 'typing',
          clientId: id,
          userId: meta?.userId,
          username: meta?.username,
          isTyping: message.isTyping,
        }), ws);
      }
      break;
    }
    case 'ping': {
      ws.send(JSON.stringify({ type: 'pong', timestamp: Date.now() }));
      break;
    }
    default: {
      // Unknown message type — ignore gracefully
      break;
    }
  }
}

function handleJoin(ws, id, roomId, userId, username) {
  // Leave old room if any
  const oldRoom = clientRooms.get(ws);
  if (oldRoom) handleLeave(ws, id, oldRoom);

  // Initialize room
  if (!rooms.has(roomId)) {
    rooms.set(roomId, new Set());
    presence.set(roomId, new Map());
  }

  rooms.get(roomId).add(ws);
  clientRooms.set(ws, roomId);
  clientMeta.set(ws, { userId, username });

  // Update presence
  if (userId && username) {
    presence.get(roomId).set(userId, { username, lastSeen: Date.now() });
  }

  // Confirm join
  ws.send(JSON.stringify({
    type: 'joined',
    room_id: roomId,
    users: Array.from(presence.get(roomId)?.values() || []),
    message: `Joined room: ${roomId}`,
  }));

  // Notify others
  broadcastToRoom(roomId, JSON.stringify({
    type: 'user_joined',
    user_id: userId,
    username,
    totalUsers: rooms.get(roomId).size,
  }), ws);

  console.log(`  ${username || userId || id} joined room: ${roomId}`);
}

function handleLeave(ws, id, roomId) {
  if (!roomId || !rooms.has(roomId)) return;

  rooms.get(roomId).delete(ws);
  clientRooms.delete(ws);

  const meta = clientMeta.get(ws);
  if (meta?.userId && presence.has(roomId)) {
    presence.get(roomId).delete(meta.userId);
    broadcastToRoom(roomId, JSON.stringify({
      type: 'presence_update',
      users: Array.from(presence.get(roomId).values()),
    }));
  }

  broadcastToRoom(roomId, JSON.stringify({
    type: 'user_left',
    user_id: meta?.userId,
    username: meta?.username,
    totalUsers: rooms.get(roomId).size,
  }), ws);

  clientMeta.delete(ws);
  console.log(`  ${meta?.username || meta?.userId || id} left room: ${roomId}`);

  // Clean up empty rooms
  if (rooms.get(roomId).size === 0) {
    rooms.delete(roomId);
    presence.delete(roomId);
    console.log(`  Room cleaned up: ${roomId}`);
  }
}

function cleanupClient(ws, id) {
  const room = clientRooms.get(ws);
  if (room) handleLeave(ws, id, room);
  clientMeta.delete(ws);
}

function broadcastToRoom(roomId, data, excludeWs) {
  const room = rooms.get(roomId);
  if (!room) return;

  for (const client of room) {
    if (client !== excludeWs && client.readyState === 1 /* OPEN */) {
      client.send(data);
    }
  }
}

function broadcastToAll(data, excludeWs = null) {
  for (const client of wss.clients) {
    if (client !== excludeWs && client.readyState === 1) {
      client.send(data);
    }
  }
}

function broadcastToAllExcept(ws, data, id) {
  for (const client of wss.clients) {
    if (client !== ws && client.readyState === 1) {
      client.send(data);
    }
  }
}

// Periodic cleanup of stale presence (every 60 seconds)
setInterval(() => {
  const now = Date.now();
  for (const [roomId, userMap] of presence) {
    for (const [userId, data] of userMap) {
      if (now - data.lastSeen > 300000) { // 5 minutes
        userMap.delete(userId);
      }
    }
  }
}, 60000);

server.listen(PORT, '0.0.0.0', () => {
  console.log(`🟢 Orbifon Workspace Server v2.0 running on port ${PORT}`);
  console.log(`   Health: http://localhost:${PORT}/health`);
  console.log(`   Rooms: http://localhost:${PORT}/rooms`);
  console.log(`   WebSocket: ws://localhost:${PORT}`);
});
