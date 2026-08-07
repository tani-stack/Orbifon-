/**
 * ORBIFON PRODUCTION API SERVER
 * Enterprise-grade Fastify application with security, monitoring, and optimization
 */

import Fastify, { FastifyInstance, FastifyRequest, FastifyReply } from 'fastify';
import fastifyJwt from '@fastify/jwt';
import fastifyCors from '@fastify/cors';
import fastifyHelmet from '@fastify/helmet';
import fastifyRateLimit from '@fastify/rate-limit';
import fastifyHealthcheck from 'fastify-healthcheck';
import * as Sentry from '@sentry/node';
import { createClient } from '@supabase/supabase-js';
import redis from './lib/redis';
import logger from './lib/logger';
import { validateEnv } from './lib/validateEnv';

// Validate environment variables
validateEnv();

// Initialize Sentry for error tracking
Sentry.init({
  dsn: process.env.SENTRY_DSN,
  environment: process.env.NODE_ENV,
  tracesSampleRate: parseFloat(process.env.SENTRY_TRACES_SAMPLE_RATE || '0.1'),
  integrations: [
    new Sentry.Integrations.Http({ tracing: true }),
  ],
});

// Initialize Fastify
const fastify: FastifyInstance = Fastify({
  logger: logger,
  requestTimeout: 30000,
  bodyLimit: 1048576, // 1MB
});

// ============================================================
// SECURITY MIDDLEWARE
// ============================================================

// Helmet for security headers
fastify.register(fastifyHelmet, {
  contentSecurityPolicy: {
    directives: {
      defaultSrc: ["'self'"],
      styleSrc: ["'self'", "'unsafe-inline'"],
      scriptSrc: ["'self'"],
      imgSrc: ["'self'", 'data:', 'https:', process.env.S3_CDN_URL],
      connectSrc: ["'self'", 'https:', 'wss:'],
    },
  },
  hsts: {
    maxAge: 31536000,
    includeSubDomains: true,
    preload: true,
  },
  frameguard: { action: 'deny' },
  xssFilter: true,
  noSniff: true,
  referrerPolicy: { policy: 'strict-origin-when-cross-origin' },
});

// CORS
fastify.register(fastifyCors, {
  origin: (process.env.CORS_ORIGINS || 'https://orbifon.com').split(','),
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
  exposedHeaders: ['X-Total-Count', 'X-Page-Count'],
  maxAge: 86400,
});

// Rate limiting
fastify.register(fastifyRateLimit, {
  max: parseInt(process.env.RATE_LIMIT_MAX_REQUESTS || '100'),
  timeWindow: process.env.RATE_LIMIT_WINDOW_MS || '15 minutes',
  cache: 10000,
  allowList: ['127.0.0.1'],
  redis: redis,
  skip: (request: FastifyRequest) => {
    return request.url.includes('/health') || request.url.includes('/metrics');
  },
});

// JWT Authentication
fastify.register(fastifyJwt, {
  secret: process.env.JWT_SECRET!,
  verify: {
    aud: 'authenticated',
  },
});

// Health check
fastify.register(fastifyHealthcheck);

// ============================================================
// ERROR HANDLING & MONITORING
// ============================================================

// Sentry error handler
fastify.setErrorHandler((error, request, reply) => {
  logger.error({
    err: error,
    url: request.url,
    method: request.method,
    userId: request.user?.sub,
  });

  Sentry.captureException(error, {
    contexts: {
      fastify: {
        url: request.url,
        method: request.method,
        statusCode: reply.statusCode,
      },
    },
  });

  // Generic error response (don't leak internals)
  const statusCode = error.statusCode || 500;
  reply.status(statusCode).send({
    error: true,
    message: statusCode === 500 ? 'Internal Server Error' : error.message,
    requestId: request.id,
  });
});

// Request logging middleware
fastify.addHook('onRequest', async (request, reply) => {
  request.startTime = Date.now();
  logger.info({
    method: request.method,
    url: request.url,
    ip: request.ip,
  });
});

// Response logging
fastify.addHook('onResponse', async (request, reply) => {
  const duration = Date.now() - (request.startTime || Date.now());
  logger.info({
    method: request.method,
    url: request.url,
    statusCode: reply.statusCode,
    duration: `${duration}ms`,
  });
});

// ============================================================
// API ROUTES
// ============================================================

// Health endpoint
fastify.get('/health', async (request, reply) => {
  const dbHealth = await checkDatabaseHealth();
  const redisHealth = await checkRedisHealth();

  if (!dbHealth || !redisHealth) {
    return reply.status(503).send({
      status: 'unhealthy',
      database: dbHealth ? 'ok' : 'down',
      redis: redisHealth ? 'ok' : 'down',
    });
  }

  return {
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    database: 'ok',
    redis: 'ok',
  };
});

// Ready endpoint (for Kubernetes)
fastify.get('/ready', async (request, reply) => {
  const ready = await isReady();
  if (!ready) {
    return reply.status(503).send({ ready: false });
  }
  return { ready: true };
});

// Metrics endpoint (Prometheus)
fastify.get('/metrics', async (request, reply) => {
  // Implement Prometheus metrics
  return reply.header('Content-Type', 'text/plain').send(
    getPrometheusMetrics()
  );
});

// API Routes
fastify.register(async (fastify) => {
  // Auth routes
  fastify.register(require('./routes/auth'), { prefix: '/auth' });

  // Posts routes
  fastify.register(require('./routes/posts'), { prefix: '/posts' });

  // Users routes
  fastify.register(require('./routes/users'), { prefix: '/users' });

  // Messages routes
  fastify.register(require('./routes/messages'), { prefix: '/messages' });

  // Content moderation
  fastify.register(require('./routes/moderation'), { prefix: '/moderation' });
});

// 404 handler
fastify.setNotFoundHandler((request, reply) => {
  reply.status(404).send({
    error: true,
    message: 'Route not found',
    path: request.url,
  });
});

// ============================================================
// UTILITY FUNCTIONS
// ============================================================

async function checkDatabaseHealth(): Promise<boolean> {
  try {
    const client = createClient(
      process.env.SUPABASE_URL!,
      process.env.SERVICE_ROLE_KEY!
    );
    const { error } = await client.from('profiles').select('id').limit(1);
    return !error;
  } catch (error) {
    logger.error('Database health check failed:', error);
    return false;
  }
}

async function checkRedisHealth(): Promise<boolean> {
  try {
    await redis.ping();
    return true;
  } catch (error) {
    logger.error('Redis health check failed:', error);
    return false;
  }
}

async function isReady(): Promise<boolean> {
  const dbHealth = await checkDatabaseHealth();
  const redisHealth = await checkRedisHealth();
  return dbHealth && redisHealth;
}

function getPrometheusMetrics(): string {
  // Implement Prometheus metrics collection
  return `# HELP orbifon_requests_total Total requests
# TYPE orbifon_requests_total counter
orbifon_requests_total{method="GET",status="200"} 1024
`;
}

// ============================================================
// GRACEFUL SHUTDOWN
// ============================================================

const gracefulShutdown = async (signal: string) => {
  logger.info(`\n${signal} signal received: closing HTTP server`);

  try {
    // Close Fastify
    await fastify.close();
    logger.info('Fastify server closed');

    // Close Redis
    await redis.quit();
    logger.info('Redis connection closed');

    // Flush Sentry events
    await Sentry.close(2000);
    logger.info('Sentry flushed');

    process.exit(0);
  } catch (error) {
    logger.error('Error during graceful shutdown:', error);
    process.exit(1);
  }
};

process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));

// ============================================================
// START SERVER
# ============================================================

const startServer = async () => {
  try {
    await fastify.listen({ port: 3000, host: '0.0.0.0' });
    logger.info('✅ Orbifon API Server running on http://0.0.0.0:3000');
  } catch (err) {
    logger.error(err);
    Sentry.captureException(err);
    process.exit(1);
  }
};

startServer();

export default fastify;
