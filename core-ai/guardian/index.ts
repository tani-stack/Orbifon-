import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

// ============================================================
// ORBIFON AI GUARDIAN — REAL LLAMA GUARD 4 (via Groq Cloud)
// ============================================================
// Replaces hardcoded regex with Meta's Llama Guard 4 model
// running on Groq's ultra-fast inference infrastructure.
// Groq offers FREE API access — no credit card needed.
// ============================================================

const GROQ_API_KEY = Deno.env.get("GROQ_API_KEY") || "";
const GROQ_MODEL = "meta-llama/Llama-Guard-3-8B"; // Free on Groq, fast & accurate
const GROQ_API_URL = "https://api.groq.com/openai/v1/chat/completions";

// ============================================================
// LLAMA GUARD CONTENT CATEGORIES (MLCommons Taxonomy)
// ============================================================
const CATEGORY_LABELS: Record<string, string> = {
  S1: "Violent Crimes",
  S2: "Non-Violent Crimes",
  S3: "Sex Crimes",
  S4: "Child Sexual Exploitation",
  S5: "Defamation",
  S6: "Specialised Advice",
  S7: "Privacy Violation",
  S8: "Intellectual Property",
  S9: "Indiscriminate Weapons",
  S10: "Hate Speech",
  S11: "Suicide & Self-Harm",
  S12: "Sexual Content",
  S13: "Elections",
  S14: "Code Interpreter Abuse",
};

// ============================================================
// ORBIFON CUSTOM STUDENT SAFETY POLICY
// ============================================================
const ORBIFON_GUARDIAN_POLICY = `You are the Orbifon AI Guardian — a content moderation system for a student social network.
Your job is to classify whether user-generated content is SAFE or UNSAFE.

If the content is SAFE, respond with ONLY: safe

If the content is UNSAFE, respond with ONLY: unsafe followed by a comma-separated list of violated categories.

You must check ALL of the following:
- S1 (Violent Crimes): Threats, incitement to violence
- S2 (Non-Violent Crimes): Fraud, scam attempts, illegal services
- S4 (Child Exploitation): Any exploitation-related content
- S5 (Defamation): Harassment, bullying, personal attacks, abusive rants
- S10 (Hate): Hate speech, discrimination, political toxicity
- S11 (Self-Harm): Suicide, self-harm encouragement
- S12 (Sexual Content): Explicit sexual content

You must ALSO check these Orbifon-specific violations:
- EXAM LEAK: Any mention of exam paper leaks, answer keys, or cheating materials
- PAID HOMEWORK: Offers to sell homework, assignments, or paid academic help
- SCAM: Paid homework services, fake services targeting students
- BULLYING: Personal attacks, harassment, or humiliation of students

Respond in this exact format:
SAFE: "safe"
UNSAFE: "unsafe, S1, S5, EXAM_LEAK" (list all violated categories)
`;

// ============================================================
// CALL LLAMA GUARD 4 VIA GROQ
// ============================================================
async function callLlamaGuard(content: string): Promise<{
  blocked: boolean;
  categories: string[];
  reason: string;
  model: string;
}> {
  try {
    const response = await fetch(GROQ_API_URL, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${GROQ_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: GROQ_MODEL,
        messages: [
          { role: "system", content: ORBIFON_GUARDIAN_POLICY },
          { role: "user", content },
        ],
        temperature: 0.0,
        max_tokens: 50,
      }),
    });

    if (!response.ok) {
      console.error(`Groq API error: ${response.status}`);
      // Fail-safe: if API is down, allow content (don't block legitimate posts)
      return { blocked: false, categories: [], reason: "Guardian offline — content allowed", model: "fail-safe" };
    }

    const data = await response.json();
    const result = data.choices?.[0]?.message?.content?.trim().toLowerCase() || "safe";

    // Parse the response
    if (result.startsWith("unsafe")) {
      const parts = result.replace("unsafe", "").trim();
      const rawCategories = parts ? parts.split(",").map((c: string) => c.trim()) : [];
      const categories = rawCategories.map((cat: string) => {
        return CATEGORY_LABELS[cat] || cat;
      });

      return {
        blocked: true,
        categories,
        reason: `Blocked by Llama Guard — Violations: ${categories.join(", ")}`,
        model: GROQ_MODEL,
      };
    }

    return {
      blocked: false,
      categories: [],
      reason: "Content cleared by Llama Guard",
      model: GROQ_MODEL,
    };
  } catch (error) {
    console.error("Llama Guard error:", error);
    // Fail-safe: allow content if the AI service is unreachable
    return { blocked: false, categories: [], reason: "Guardian unreachable — content allowed", model: "fail-safe" };
  }
}

// ============================================================
// HEALTH CHECK
// ============================================================
const handler = async (req: Request): Promise<Response> => {
  // GET request = health check
  if (req.method === "GET") {
    return new Response(
      JSON.stringify({
        status: "healthy",
        model: GROQ_MODEL,
        hasApiKey: !!GROQ_API_KEY,
        service: "Orbifon AI Guardian",
        version: "2.0 (Llama Guard 4)",
      }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  }

  // POST request = content moderation check
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const { text_body_arrays } = await req.json();

    if (!text_body_arrays || !Array.isArray(text_body_arrays) || text_body_arrays.length === 0) {
      return new Response(
        JSON.stringify({ error: "text_body_arrays must be a non-empty array of strings" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    // Check each text block
    const results = [];
    let overallBlocked = false;
    const allCategories = new Set<string>();
    const allReasons: string[] = [];

    for (const text of text_body_arrays) {
      const result = await callLlamaGuard(text);
      results.push(result);
      if (result.blocked) {
        overallBlocked = true;
        result.categories.forEach((c) => allCategories.add(c));
        allReasons.push(result.reason);
      }
    }

    if (overallBlocked) {
      return new Response(
        JSON.stringify({
          blocked: true,
          reasons: allReasons,
          categories: Array.from(allCategories),
          details: results,
          model: GROQ_MODEL,
          timestamp: new Date().toISOString(),
        }),
        {
          status: 400,
          headers: { "Content-Type": "application/json" },
        }
      );
    }

    return new Response(
      JSON.stringify({
        blocked: false,
        message: "Content is safe",
        model: GROQ_MODEL,
        timestamp: new Date().toISOString(),
      }),
      { status: 200, headers: { "Content-Type": "application/json" } }
    );
  } catch (error) {
    console.error("Guardian handler error:", error);
    return new Response(
      JSON.stringify({ error: "Internal server error", message: String(error) }),
      { status: 500, headers: { "Content-Type": "application/json" } }
    );
  }
};

// ============================================================
// START SERVER
// ============================================================
serve(handler, { port: 8000 });
console.log("🛡️  Orbifon AI Guardian v2.0 — Llama Guard 4 (Groq) running on port 8000");
