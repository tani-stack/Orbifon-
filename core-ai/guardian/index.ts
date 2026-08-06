import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  const { text_body_arrays } = await req.json();

  const toxicKeywords = [
    /political toxicity/i,
    /abusive rants/i,
    /scam/i,
    /exam paper leak/i,
    /paid homework/i,
    /assignment help for money/i
  ];

  for (const text of text_body_arrays) {
    for (const keyword of toxicKeywords) {
      if (keyword.test(text)) {
        return new Response(JSON.stringify({ blocked: true, reason: `Content blocked due to: ${keyword.source}` }), {
          status: 400,
          headers: { "Content-Type": "application/json" },
        });
      }
    }
  }

  return new Response(JSON.stringify({ blocked: false }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
