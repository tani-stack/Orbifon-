import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

// ============================================================
// ORBIFON LOFI AUDIO STREAM SERVICE
// ============================================================
// Provides curated lofi study music streams + sync state
// Runs on port 8001
// ============================================================

interface StreamState {
  activeStream: string;
  listeners: number;
  startedAt: string;
  playlist: { id: string; title: string; url: string; thumbnail: string }[];
}

// Curated study music playlist
const PLAYLIST = [
  {
    id: "lofi-girl",
    title: "Lofi Girl — lofi hip hop radio",
    url: "https://www.youtube.com/watch?v=jfKfPfyJRdk",
    thumbnail: "https://img.youtube.com/vi/jfKfPfyJRdk/mqdefault.jpg",
  },
  {
    id: "chillhop",
    title: "Chillhop Music — lofi hip hop radio",
    url: "https://www.youtube.com/watch?v=DWMPe4Q1j14",
    thumbnail: "https://img.youtube.com/vi/DWMPe4Q1j14/mqdefault.jpg",
  },
  {
    id: "jazz-hop",
    title: "The Jazz Hop Cafe — lofi hip hop radio",
    url: "https://www.youtube.com/watch?v=rUxyKA_-grg",
    thumbnail: "https://img.youtube.com/vi/rUxyKA_-grg/mqdefault.jpg",
  },
  {
    id: "study-beats",
    title: "Study Beats — Focus Music",
    url: "https://www.youtube.com/watch?v=5qap5aO4i9A",
    thumbnail: "https://img.youtube.com/vi/5qap5aO4i9A/mqdefault.jpg",
  },
  {
    id: "deep-focus",
    title: "Deep Focus — Ambient Study Music",
    url: "https://www.youtube.com/watch?v=wpQiV-5BnLQ",
    thumbnail: "https://img.youtube.com/vi/wpQiV-5BnLQ/mqdefault.jpg",
  },
];

// Shared state across all requests (in-memory)
let state: StreamState = {
  activeStream: PLAYLIST[0].id,
  listeners: 0,
  startedAt: new Date().toISOString(),
  playlist: PLAYLIST,
};

const handler = async (req: Request): Promise<Response> => {
  const url = new URL(req.url);
  const path = url.pathname;

  // GET /playlist — List all available streams
  if (req.method === "GET" && path === "/playlist") {
    return new Response(
      JSON.stringify({ playlist: PLAYLIST, active: state.activeStream }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  // GET /state — Get current stream state
  if (req.method === "GET" && path === "/state") {
    return new Response(
      JSON.stringify(state),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  // POST /switch — Switch active stream
  if (req.method === "POST" && path === "/switch") {
    try {
      const { stream_id } = await req.json();
      const stream = PLAYLIST.find((s) => s.id === stream_id);
      if (!stream) {
        return new Response(
          JSON.stringify({ error: "Invalid stream_id" }),
          { status: 400, headers: { "Content-Type": "application/json" } }
        );
      }
      state.activeStream = stream_id;
      state.startedAt = new Date().toISOString();
      return new Response(
        JSON.stringify({ switched: true, stream, state }),
        { status: 200, headers: { "Content-Type": "application/json" } }
      );
    } catch {
      return new Response(
        JSON.stringify({ error: "Invalid request body" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }
  }

  // GET / — Default: return all streams (backward compatible)
  if (req.method === "GET" && path === "/") {
    return new Response(
      JSON.stringify({
        streams: PLAYLIST.map((s) => s.url),
        playlist: PLAYLIST,
        active: state.activeStream,
        service: "Orbifon Lofi Audio Stream",
        version: "2.0",
      }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  return new Response("Not Found", { status: 404 });
};

serve(handler, { port: 8001 });
console.log("🎵 Orbifon Lofi Audio Stream running on port 8001");
