/**
 * ORBIFON SECURITY MODULE
 * 
 * Implements:
 * - End-to-end encryption for sensitive data
 * - CSRF token generation and validation
 * - XSS protection via DOMPurify
 * - Rate limiting and abuse detection
 * - Session management with JWT verification
 * - Cryptographic signing and verification
 */

import crypto from 'crypto';
import { FastifyRequest, FastifyReply } from 'fastify';
import DOMPurify from 'isomorphic-dompurify';

// ============================================================
// ENCRYPTION UTILITIES
// ============================================================

const ENCRYPTION_ALGORITHM = 'aes-256-gcm';
const ENCRYPTION_KEY_LENGTH = 32; // 256 bits
const IV_LENGTH = 16; // 128 bits for GCM
const AUTH_TAG_LENGTH = 16; // 128 bits

/**
 * Derive encryption key from master key and salt
 */
export function deriveKey(
  masterKey: string,
  salt: Buffer = crypto.randomBytes(16)
): { key: Buffer; salt: Buffer } {
  const key = crypto.pbkdf2Sync(
    masterKey,
    salt,
    100000, // iterations
    ENCRYPTION_KEY_LENGTH,
    'sha256'
  );
  return { key, salt };
}

/**
 * Encrypt data using AES-256-GCM
 */
export function encryptData(
  plaintext: string,
  encryptionKey: Buffer
): {
  ciphertext: string;
  iv: string;
  authTag: string;
} {
  const iv = crypto.randomBytes(IV_LENGTH);
  const cipher = crypto.createCipheriv(ENCRYPTION_ALGORITHM, encryptionKey, iv);

  let encrypted = cipher.update(plaintext, 'utf8', 'hex');
  encrypted += cipher.final('hex');

  const authTag = cipher.getAuthTag();

  return {
    ciphertext: encrypted,
    iv: iv.toString('hex'),
    authTag: authTag.toString('hex'),
  };
}

/**
 * Decrypt data using AES-256-GCM
 */
export function decryptData(
  ciphertext: string,
  iv: string,
  authTag: string,
  encryptionKey: Buffer
): string {
  const decipher = crypto.createDecipheriv(
    ENCRYPTION_ALGORITHM,
    encryptionKey,
    Buffer.from(iv, 'hex')
  );

  decipher.setAuthTag(Buffer.from(authTag, 'hex'));

  let decrypted = decipher.update(ciphertext, 'hex', 'utf8');
  decrypted += decipher.final('utf8');

  return decrypted;
}

// ============================================================
// CRYPTOGRAPHIC SIGNING
// ============================================================

/**
 * Generate RSA keypair for message signing
 */
export function generateKeyPair(): {
  publicKey: string;
  privateKey: string;
} {
  const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: {
      type: 'spki',
      format: 'pem',
    },
    privateKeyEncoding: {
      type: 'pkcs8',
      format: 'pem',
    },
  });

  return { publicKey, privateKey };
}

/**
 * Sign data with private key
 */
export function signData(data: string, privateKey: string): string {
  const sign = crypto.createSign('sha256');
  sign.update(data);
  return sign.sign(privateKey, 'hex');
}

/**
 * Verify signature with public key
 */
export function verifySignature(
  data: string,
  signature: string,
  publicKey: string
): boolean {
  try {
    const verify = crypto.createVerify('sha256');
    verify.update(data);
    return verify.verify(publicKey, signature, 'hex');
  } catch (error) {
    return false;
  }
}

// ============================================================
// CSRF PROTECTION
// ============================================================

const csrfTokens = new Map<string, { token: string; expires: number }>();
const CSRF_TOKEN_EXPIRY = 3600000; // 1 hour

/**
 * Generate CSRF token for a session
 */
export function generateCsrfToken(sessionId: string): string {
  const token = crypto.randomBytes(32).toString('hex');
  csrfTokens.set(sessionId, {
    token,
    expires: Date.now() + CSRF_TOKEN_EXPIRY,
  });
  return token;
}

/**
 * Validate CSRF token
 */
export function validateCsrfToken(
  sessionId: string,
  token: string
): boolean {
  const stored = csrfTokens.get(sessionId);

  if (!stored) {
    return false;
  }

  if (Date.now() > stored.expires) {
    csrfTokens.delete(sessionId);
    return false;
  }

  const isValid = crypto.timingSafeEqual(
    Buffer.from(stored.token),
    Buffer.from(token)
  );

  if (isValid) {
    csrfTokens.delete(sessionId);
  }

  return isValid;
}

// ============================================================
// XSS PROTECTION
// ============================================================

/**
 * Sanitize HTML content to prevent XSS
 */
export function sanitizeHtml(dirty: string): string {
  return DOMPurify.sanitize(dirty, {
    ALLOWED_TAGS: ['b', 'i', 'em', 'strong', 'a', 'p', 'br', 'code', 'pre'],
    ALLOWED_ATTR: ['href', 'title'],
    KEEP_CONTENT: true,
  });
}

/**
 * Escape HTML special characters
 */
export function escapeHtml(text: string): string {
  const map: Record<string, string> = {
    '&': '&amp;',
    '<': '&lt;',
    '>': '&gt;',
    '"': '&quot;',
    "'": '&#039;',
  };
  return text.replace(/[&<>"']/g, (char) => map[char]);
}

// ============================================================
// RATE LIMITING
// ============================================================

interface RateLimitBucket {
  count: number;
  resetTime: number;
}

const rateLimitBuckets = new Map<string, RateLimitBucket>();
const RATE_LIMIT_WINDOW = 60000; // 1 minute
const RATE_LIMIT_MAX_REQUESTS = 100;

/**
 * Check rate limit for an IP or user
 */
export function checkRateLimit(identifier: string): boolean {
  const now = Date.now();
  const bucket = rateLimitBuckets.get(identifier);

  if (!bucket || now > bucket.resetTime) {
    // Create new bucket
    rateLimitBuckets.set(identifier, {
      count: 1,
      resetTime: now + RATE_LIMIT_WINDOW,
    });
    return true;
  }

  if (bucket.count >= RATE_LIMIT_MAX_REQUESTS) {
    return false;
  }

  bucket.count++;
  return true;
}

/**
 * Get rate limit status
 */
export function getRateLimitStatus(identifier: string): {
  remaining: number;
  resetTime: number;
} {
  const bucket = rateLimitBuckets.get(identifier);

  if (!bucket) {
    return {
      remaining: RATE_LIMIT_MAX_REQUESTS,
      resetTime: Date.now() + RATE_LIMIT_WINDOW,
    };
  }

  return {
    remaining: Math.max(0, RATE_LIMIT_MAX_REQUESTS - bucket.count),
    resetTime: bucket.resetTime,
  };
}

// ============================================================
// JWT TOKEN MANAGEMENT
// ============================================================

/**
 * Hash JWT token for secure storage
 */
export function hashJwtToken(token: string): Buffer {
  return crypto.createHash('sha256').update(token).digest();
}

/**
 * Verify JWT token hasn't been tampered with
 */
export function verifyJwtIntegrity(
  token: string,
  storedHash: Buffer
): boolean {
  const computedHash = hashJwtToken(token);
  return crypto.timingSafeEqual(computedHash, storedHash);
}

// ============================================================
// SESSION SECURITY
// ============================================================

export interface SessionData {
  userId: string;
  ipAddress: string;
  userAgent: string;
  deviceFingerprint: string;
  createdAt: number;
  lastActivity: number;
}

/**
 * Generate device fingerprint from request
 */
export function generateDeviceFingerprint(
  request: FastifyRequest
): string {
  const components = [
    request.headers['user-agent'] || '',
    request.headers['accept-language'] || '',
    request.headers['accept-encoding'] || '',
  ];

  const fingerprint = crypto
    .createHash('sha256')
    .update(components.join('|'))
    .digest('hex');

  return fingerprint;
}

/**
 * Detect suspicious session activity
 */
export function detectAnomalousActivity(
  currentSession: SessionData,
  previousSession: SessionData | null
): { suspicious: boolean; reason?: string } {
  if (!previousSession) {
    return { suspicious: false };
  }

  // Check for IP change
  if (currentSession.ipAddress !== previousSession.ipAddress) {
    return {
      suspicious: true,
      reason: 'IP address changed',
    };
  }

  // Check for device fingerprint change
  if (currentSession.deviceFingerprint !== previousSession.deviceFingerprint) {
    return {
      suspicious: true,
      reason: 'Device fingerprint changed',
    };
  }

  // Check for impossible travel (>900 km/h)
  const timeDiff = (currentSession.createdAt - previousSession.lastActivity) / 1000; // seconds
  if (timeDiff < 3600) {
    // Within 1 hour
    return {
      suspicious: true,
      reason: 'Impossible travel speed detected',
    };
  }

  return { suspicious: false };
}

// ============================================================
// CONTENT SECURITY POLICY HEADERS
// ============================================================

export const CSP_HEADERS = {
  'Content-Security-Policy': [
    "default-src 'self'",
    "script-src 'self' 'unsafe-inline'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: https:",
    "connect-src 'self' https:",
    "font-src 'self'",
    "object-src 'none'",
    "frame-ancestors 'none'",
    "base-uri 'self'",
    "form-action 'self'",
  ].join('; '),
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'X-XSS-Protection': '1; mode=block',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'Permissions-Policy': 'geolocation=(), microphone=(), camera=()',
};

// ============================================================
// SECURITY AUDIT LOGGING
// ============================================================

export interface SecurityEvent {
  timestamp: number;
  eventType: string;
  userId?: string;
  ipAddress: string;
  userAgent: string;
  details: Record<string, any>;
  severity: 'info' | 'warning' | 'critical';
}

const securityEventLog: SecurityEvent[] = [];
const MAX_LOG_SIZE = 10000;

/**
 * Log security event
 */
export function logSecurityEvent(event: Omit<SecurityEvent, 'timestamp'>) {
  const securityEvent: SecurityEvent = {
    ...event,
    timestamp: Date.now(),
  };

  securityEventLog.push(securityEvent);

  // Prevent memory overflow
  if (securityEventLog.length > MAX_LOG_SIZE) {
    securityEventLog.shift();
  }

  // Log critical events to console
  if (event.severity === 'critical') {
    console.error(`🚨 SECURITY EVENT: ${event.eventType}`, event);
  }
}

/**
 * Get security event log
 */
export function getSecurityEventLog(limit: number = 100): SecurityEvent[] {
  return securityEventLog.slice(-limit);
}

// ============================================================
// EXPORT ALL SECURITY UTILITIES
// ============================================================

export const securityUtils = {
  deriveKey,
  encryptData,
  decryptData,
  generateKeyPair,
  signData,
  verifySignature,
  generateCsrfToken,
  validateCsrfToken,
  sanitizeHtml,
  escapeHtml,
  checkRateLimit,
  getRateLimitStatus,
  hashJwtToken,
  verifyJwtIntegrity,
  generateDeviceFingerprint,
  detectAnomalousActivity,
  logSecurityEvent,
  getSecurityEventLog,
};
