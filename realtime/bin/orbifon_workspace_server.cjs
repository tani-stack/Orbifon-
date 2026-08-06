const WebSocket = require("ws");
const Y = require("yjs");

const wss = new WebSocket.Server({ noServer: true });

const setupWSConnection = (conn, req) => {
  conn.on("message", (message) => {
    // Broadcast the message to all other clients
    wss.clients.forEach((client) => {
      if (client !== conn && client.readyState === WebSocket.OPEN) {
        client.send(message);
      }
    });
  });

  conn.on("close", () => {
    // Cleanup
  });
};

wss.on("connection", setupWSConnection);

const server = require("http").createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/plain" });
  res.end("Orbifon Workspace Server is running");
});

server.on("upgrade", (request, socket, head) => {
  wss.handleUpgrade(request, socket, head, (ws) => {
    wss.emit("connection", ws, request);
  });
});

const port = process.env.PORT || 8080;
server.listen(port, () => {
  console.log(`Listening on http://localhost:${port}`);
});
