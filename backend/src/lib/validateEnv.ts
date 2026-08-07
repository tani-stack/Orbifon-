/**
 * Environment Variable Validation
 * Ensures all required variables are present
 */

import { logger } from './logger';

const REQUIRED_ENV_VARS = [
  'NODE_ENV',
  'JWT_SECRET',
  'POSTGRES_HOST',
  'POSTGRES_DB',
  'POSTGRES_USER',
  'POSTGRES_PASSWORD',
  'REDIS_URL',
  'SUPABASE_URL',
  'SERVICE_ROLE_KEY',
  'ANON_KEY',
  'GROQ_API_KEY',
  'SENTRY_DSN',
];

const OPTIONAL_ENV_VARS = [
  'CORS_ORIGINS',
  'RATE_LIMIT_MAX_REQUESTS',
  'LOG_LEVEL',
  'AWS_ACCESS_KEY_ID',
  'AWS_SECRET_ACCESS_KEY',
];

export function validateEnv(): void {
  const missing: string[] = [];

  // Check required variables
  for (const envVar of REQUIRED_ENV_VARS) {
    if (!process.env[envVar]) {
      missing.push(envVar);
    }
  }

  if (missing.length > 0) {
    throw new Error(
      `Missing required environment variables: ${missing.join(', ')}`
    );
  }

  // Validate JWT Secret length
  if ((process.env.JWT_SECRET || '').length < 32) {
    throw new Error('JWT_SECRET must be at least 32 characters long');
  }

  // Validate NODE_ENV
  if (!['development', 'staging', 'production'].includes(process.env.NODE_ENV!)) {
    throw new Error('NODE_ENV must be development, staging, or production');
  }

  logger.info('✅ Environment variables validated');
}
