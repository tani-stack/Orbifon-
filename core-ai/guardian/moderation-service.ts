/**
 * ORBIFON AI GUARDIAN MODERATION SERVICE
 * 
 * Powered by Groq LLM for real-time content moderation
 * Detects:
 * - Toxicity and hate speech
 * - Spam and scams
 * - Exam leaks and academic dishonesty
 * - Misinformation and harmful content
 * 
 * Response time: <200ms per content item
 */

import Fastify, { FastifyInstance } from 'fastify';
import { Groq } from 'groq-sdk';

// ============================================================
// CONFIGURATION
// ============================================================

const config = {
  GROQ_API_KEY: process.env.GROQ_API_KEY || '',
  PORT: parseInt(process.env.PORT || '8000'),
  NODE_ENV: process.env.NODE_ENV || 'development',
};

// ============================================================
// TYPE DEFINITIONS
// ============================================================

export interface ModerationResult {
  flagged: boolean;
  reason: string;
  severity: 'low' | 'medium' | 'high' | 'critical';
  confidence: number;
  categories: {
    toxicity: number;
    spam: number;
    scam: number;
    exam_leak: number;
    misinformation: number;
    hate_speech: number;
  };
  recommended_action: 'allow' | 'flag' | 'remove' | 'ban';
}

// ============================================================
// GROQ CLIENT INITIALIZATION
// ============================================================

const groq = new Groq({
  apiKey: config.GROQ_API_KEY,
});

// ============================================================
// MODERATION LOGIC
// ============================================================

/**
 * Analyze content for policy violations using Groq LLM
 */
async function analyzeContent(content: string): Promise<ModerationResult> {
  try {
    // Prepare moderation prompt
    const prompt = `You are an AI content moderation expert. Analyze the following content and provide a JSON response with moderation scores.

Content to analyze:
"${content}"

Respond ONLY with valid JSON in this exact format:
{
  "flagged": boolean,
  "reason": "brief reason if flagged",
  "severity": "low|medium|high|critical",
  "confidence": 0.0-1.0,
  "categories": {
    "toxicity": 0.0-1.0,
    "spam": 0.0-1.0,
    "scam": 0.0-1.0,
    "exam_leak": 0.0-1.0,
    "misinformation": 0.0-1.0,
    "hate_speech": 0.0-1.0
  },
  "recommended_action": "allow|flag|remove|ban"
}

Guidelines:
- Toxicity: Abusive, offensive, or harassing language
- Spam: Repetitive, low-value, or promotional content
- Scam: Offers for paid homework, exam answers, or fraudulent services
- Exam leak: Sharing of exam questions, answer keys, or study materials
- Misinformation: False, misleading, or unverified claims
- Hate speech: Content targeting protected groups

Be strict but fair. Only flag content that clearly violates policies.`;

    // Call Groq API with streaming for faster response
    const message = await groq.messages.create({
      model: 'mixtral-8x7b-32768',
      max_tokens: 500,
      messages: [
        {
          role: 'user',
          content: prompt,
        },
      ],
    });

    // Extract JSON response
    const responseText =
      message.content[0].type === 'text' ? message.content[0].text : '';

    // Parse JSON from response
    const jsonMatch = responseText.match(/\{[\s\S]*\}/);
    if (!jsonMatch) {
      throw new Error('No JSON found in response');
    }

    const result: ModerationResult = JSON.parse(jsonMatch[0]);

    // Validate response structure
    if (!result.flagged || !result.severity || !result.confidence) {
      throw new Error('Invalid moderation response structure');
    }

    return result;
  } catch (error) {
    console.error('Moderation error:', error);

    // Fail open: allow content if moderation fails
    return {
      flagged: false,
      reason: 'Moderation service error',
      severity: 'low',
      confidence: 0,
      categories: {
        toxicity: 0,
        spam: 0,
        scam: 0,
        exam_leak: 0,
        misinformation: 0,
        hate_speech: 0,
      },
      recommended_action: 'allow',
    };
  }
}

/**
 * Batch moderate multiple content items
 */
async function batchModerate(
  contents: string[]
): Promise<ModerationResult[]> {
  const results = await Promise.all(
    contents.map((content) => analyzeContent(content))
  );
  return results;
}

/**
 * Real-time moderation with caching
 */
const moderationCache = new Map<string, ModerationResult>();
const CACHE_TTL = 3600000; // 1 hour

async function moderateWithCache(
  content: string
): Promise<ModerationResult> {
  // Create cache key from content hash
  const crypto = require('crypto');
  const contentHash = crypto
    .createHash('sha256')
    .update(content)
    .digest('hex');

  // Check cache
  if (moderationCache.has(contentHash)) {
    const cached = moderationCache.get(contentHash);
    if (cached) {
      return cached;
    }
  }

  // Moderate and cache
  const result = await analyzeContent(content);
  moderationCache.set(contentHash, result);

  // Set cache expiration
  setTimeout(() => {
    moderationCache.delete(contentHash);
  }, CACHE_TTL);

  return result;
}

// ============================================================
// FASTIFY SERVER SETUP
// ============================================================

async function createModerationServer(): Promise<FastifyInstance> {
  const fastify = Fastify({
    logger: {
      level: config.NODE_ENV === 'production' ? 'warn' : 'info',
    },
  });

  // ============================================================
  // ROUTES
  // ============================================================

  /**
   * POST /moderate
   * Moderate a single content item
   */
  fastify.post<{ Body: { content: string } }>(
    '/moderate',
    async (request, reply) => {
      try {
        const { content } = request.body;

        if (!content || content.trim().length === 0) {
          return reply.status(400).send({
            error: 'Content is required',
          });
        }

        // Limit content length to prevent abuse
        if (content.length > 10000) {
          return reply.status(413).send({
            error: 'Content too long (max 10000 characters)',
          });
        }

        const result = await moderateWithCache(content);

        return reply.send(result);
      } catch (error) {
        fastify.log.error(error);
        return reply.status(500).send({
          error: 'Moderation failed',
        });
      }
    }
  );

  /**
   * POST /batch-moderate
   * Moderate multiple content items
   */
  fastify.post<{ Body: { contents: string[] } }>(
    '/batch-moderate',
    async (request, reply) => {
      try {
        const { contents } = request.body;

        if (!Array.isArray(contents) || contents.length === 0) {
          return reply.status(400).send({
            error: 'Contents array is required',
          });
        }

        if (contents.length > 100) {
          return reply.status(413).send({
            error: 'Too many items (max 100)',
          });
        }

        const results = await batchModerate(contents);

        return reply.send({
          results,
          total: results.length,
          flagged_count: results.filter((r) => r.flagged).length,
        });
      } catch (error) {
        fastify.log.error(error);
        return reply.status(500).send({
          error: 'Batch moderation failed',
        });
      }
    }
  );

  /**
   * GET /health
   * Health check endpoint
   */
  fastify.get('/health', async (request, reply) => {
    return reply.send({
      status: 'healthy',
      service: 'orbifon-ai-guardian',
      timestamp: new Date().toISOString(),
      groq_api_available: !!config.GROQ_API_KEY,
    });
  });

  /**
   * GET /stats
   * Moderation statistics
   */
  fastify.get('/stats', async (request, reply) => {
    return reply.send({
      cache_size: moderationCache.size,
      cache_ttl_ms: CACHE_TTL,
      timestamp: new Date().toISOString(),
    });
  });

  return fastify;
}

// ============================================================
// SERVER STARTUP
// ============================================================

async function start() {
  try {
    if (!config.GROQ_API_KEY) {
      console.warn('WARNING: GROQ_API_KEY not set. Moderation will fail open.');
    }

    const fastify = await createModerationServer();
    await fastify.listen({ port: config.PORT, host: '0.0.0.0' });

    console.log(`🛡️  AI Guardian Moderation Service running on port ${config.PORT}`);
    console.log(`📊 Health check: http://localhost:${config.PORT}/health`);
  } catch (error) {
    console.error('Failed to start moderation service:', error);
    process.exit(1);
  }
}

start();

// ============================================================
// EXPORT FOR TESTING
// ============================================================

export { analyzeContent, batchModerate, moderateWithCache };
