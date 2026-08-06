import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const handler = async (req: Request): Promise<Response> => {
  if (req.method !== "GET") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const lofiStreams = [
    "https://www.youtube.com/watch?v=jfKfPfyJRdk", // Lofi Girl - lofi hip hop radio
    "https://www.youtube.com/watch?v=DWMPe4Q1j14", // Chillhop Music - lofi hip hop radio
    "https://www.youtube.com/watch?v=rUxyKA_-grg"  // The Jazz Hop Cafe - lofi hip hop radio
  ];

  return new Response(JSON.stringify({ streams: lofiStreams }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
};

serve(handler, { port: 8001 });
