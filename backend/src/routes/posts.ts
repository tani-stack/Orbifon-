/**
 * POSTS API ROUTES
 * Production-ready with validation, security, and monitoring
 */

import { FastifyInstance, FastifyRequest, FastifyReply } from 'fastify';
import { z } from 'zod';
import { createClient } from '@supabase/supabase-js';
import DOMPurify from 'isomorphic-dompurify';
import logger from '../lib/logger';
import redis from '../lib/redis';

const supabase = createClient(
  process.env.SUPABASE_URL!,
  process.env.SERVICE_ROLE_KEY!
);

// Validation schemas
const createPostSchema = z.object({
  content: z
    .string()
    .min(1, 'Content cannot be empty')
    .max(5000, 'Content too long')
    .transform((val) => DOMPurify.sanitize(val)),
  media_urls: z.array(z.string().url()).optional(),
  post_type: z
    .enum(['thread', 'meme', 'resource', 'audio_stage'])
    .default('thread'),
});

type CreatePostInput = z.infer<typeof createPostSchema>;

export default async function postsRoutes(fastify: FastifyInstance) {
  // ============================================================
  // GET: Fetch chronological feed (anti-algorithm)
  // ============================================================
  fastify.get<{ Querystring: { page?: string; limit?: string } }>(
    '/feed',
    { onRequest: [fastify.authenticate] },
    async (request: FastifyRequest, reply: FastifyReply) => {
      try {
        const page = Math.max(1, parseInt(request.query.page || '1'));
        const limit = Math.min(50, parseInt(request.query.limit || '20'));
        const offset = (page - 1) * limit;

        // Try cache first
        const cacheKey = `feed:page:${page}:limit:${limit}`;
        const cached = await redis.get(cacheKey);
        if (cached) {
          logger.info(`Cache hit for ${cacheKey}`);
          reply.header('X-Cache', 'HIT');
          return JSON.parse(cached);
        }

        // Fetch from database (chronological, anti-algorithm)
        const { data, error, count } = await supabase
          .from('posts')
          .select(
            `
            id,
            content,
            media_urls,
            likes_count,
            comments_count,
            created_at,
            profiles!author_id (id, username, avatar_url),
            likes!inner (user_id)
          `,
            { count: 'exact' }
          )
          .order('created_at', { ascending: false })
          .range(offset, offset + limit - 1);

        if (error) {
          logger.error('Failed to fetch feed:', error);
          return reply.status(500).send({ error: 'Failed to fetch feed' });
        }

        const response = {
          data: data || [],
          pagination: {
            page,
            limit,
            total: count || 0,
            pages: Math.ceil((count || 0) / limit),
          },
        };

        // Cache for 5 minutes
        await redis.setex(cacheKey, 300, JSON.stringify(response));
        reply.header('X-Cache', 'MISS');

        return response;
      } catch (error) {
        logger.error('Feed endpoint error:', error);
        return reply.status(500).send({ error: 'Internal server error' });
      }
    }
  );

  // ============================================================
  // POST: Create new post
  // ============================================================
  fastify.post<{ Body: CreatePostInput }>(
    '/',
    { onRequest: [fastify.authenticate] },
    async (request: FastifyRequest<{ Body: CreatePostInput }>, reply: FastifyReply) => {
      try {
        // Validate input
        const validatedData = createPostSchema.parse(request.body);

        // Call AI Guardian for content moderation
        const moderation = await checkContentSafety(validatedData.content);
        if (!moderation.safe) {
          logger.warn(`Post blocked by Guardian: ${moderation.reason}`, {
            userId: request.user.sub,
          });
          return reply.status(400).send({
            error: 'Content violates community guidelines',
            blocked_categories: moderation.categories,
          });
        }

        // Create post
        const { data: post, error } = await supabase
          .from('posts')
          .insert([
            {
              author_id: request.user.sub,
              content: validatedData.content,
              media_urls: validatedData.media_urls || [],
              post_type: validatedData.post_type,
            },
          ])
          .select()
          .single();

        if (error) {
          logger.error('Failed to create post:', error);
          return reply.status(500).send({ error: 'Failed to create post' });
        }

        // Invalidate feed cache
        await redis.del('feed:*');

        // Log action for audit
        logger.info('Post created', {
          postId: post.id,
          userId: request.user.sub,
          contentLength: validatedData.content.length,
        });

        reply.status(201);
        return { data: post };
      } catch (error) {
        if (error instanceof z.ZodError) {
          return reply.status(400).send({
            error: 'Validation failed',
            details: error.errors,
          });
        }

        logger.error('Create post error:', error);
        return reply.status(500).send({ error: 'Internal server error' });
      }
    }
  );

  // ============================================================
  // DELETE: Delete post
  // ============================================================
  fastify.delete<{ Params: { id: string } }>(
    '/:id',
    { onRequest: [fastify.authenticate] },
    async (request: FastifyRequest<{ Params: { id: string } }>, reply: FastifyReply) => {
      try {
        const { id } = request.params;

        // Get post to verify ownership
        const { data: post, error: fetchError } = await supabase
          .from('posts')
          .select('author_id')
          .eq('id', id)
          .single();

        if (fetchError || !post) {
          return reply.status(404).send({ error: 'Post not found' });
        }

        // Check authorization
        if (post.author_id !== request.user.sub) {
          logger.warn('Unauthorized post deletion attempt', {
            userId: request.user.sub,
            postId: id,
          });
          return reply.status(403).send({ error: 'Unauthorized' });
        }

        // Soft delete (update is_deleted flag)
        const { error: deleteError } = await supabase
          .from('posts')
          .update({ is_deleted: true, deleted_at: new Date() })
          .eq('id', id);

        if (deleteError) {
          return reply.status(500).send({ error: 'Failed to delete post' });
        }

        // Invalidate cache
        await redis.del('feed:*');

        logger.info('Post deleted', { postId: id, userId: request.user.sub });

        return { success: true };
      } catch (error) {
        logger.error('Delete post error:', error);
        return reply.status(500).send({ error: 'Internal server error' });
      }
    }
  );
}

// ============================================================
// AI GUARDIAN: Check content safety
// ============================================================
async function checkContentSafety(
  content: string
): Promise<{ safe: boolean; reason?: string; categories?: string[] }> {
  try {
    const response = await fetch(`${process.env.GUARDIAN_URL}/check`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ text_body_arrays: [content] }),
    });

    if (!response.ok) {
      logger.warn('Guardian API error', { status: response.status });
      // Fail secure: block if Guardian is down
      return { safe: false, reason: 'Safety check unavailable' };
    }

    const result = await response.json();

    return {
      safe: !result.blocked,
      reason: result.reasons?.[0],
      categories: result.categories,
    };
  } catch (error) {
    logger.error('Guardian error:', error);
    // Fail secure
    return { safe: false, reason: 'Safety check error' };
  }
}
