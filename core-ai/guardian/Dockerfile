# ============================================================
# ORBIFON AI GUARDIAN - PRODUCTION DOCKERFILE
# Deno-based moderation service with Groq API integration
# ============================================================

FROM denoland/deno:latest

WORKDIR /app

# Copy application files
COPY moderation-service.ts .
COPY deno.json .
COPY deno.lock .

# Cache dependencies
RUN deno cache moderation-service.ts

# Create non-root user
RUN addgroup -g 1001 -S deno && \
    adduser -S deno -u 1001

# Change ownership
RUN chown -R deno:deno /app

# Switch to non-root user
USER deno

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8000/health || exit 1

# Expose port
EXPOSE 8000

# Run application
CMD ["run", "--allow-net", "--allow-env", "moderation-service.ts"]
