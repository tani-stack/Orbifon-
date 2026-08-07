# Orbifon Production Deployment Guide

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Local Development Setup](#local-development-setup)
3. [Docker Compose Deployment](#docker-compose-deployment)
4. [Kubernetes Deployment](#kubernetes-deployment)
5. [Security Hardening](#security-hardening)
6. [Monitoring & Logging](#monitoring--logging)
7. [Backup & Disaster Recovery](#backup--disaster-recovery)
8. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### System Requirements
- **OS**: Ubuntu 22.04 LTS or CentOS 8+
- **CPU**: Minimum 4 cores (8+ recommended for production)
- **RAM**: Minimum 8GB (16GB+ recommended for production)
- **Storage**: Minimum 100GB SSD (500GB+ recommended)
- **Network**: Stable internet connection with static IP

### Software Requirements
- Docker 24.0+
- Docker Compose 2.20+
- Node.js 20.x
- PostgreSQL 15+ (for local development)
- kubectl 1.27+ (for Kubernetes deployment)
- Helm 3.12+ (for Kubernetes package management)

### Credentials & API Keys
- Supabase project credentials
- Groq API key for AI Guardian
- SendGrid API key for email notifications
- SSL/TLS certificates (Let's Encrypt recommended)
- GitHub personal access token (for CI/CD)

---

## Local Development Setup

### 1. Clone Repository
```bash
git clone https://github.com/orbifon/orbifon.git
cd orbifon
```

### 2. Install Dependencies
```bash
# Backend
cd backend/apps/api-server
npm install

# Frontend
cd ../../frontend
npm install

# AI Guardian
cd ../../core-ai/guardian
npm install
```

### 3. Configure Environment
```bash
# Copy and edit environment file
cp backend/docker/.env.example backend/docker/.env

# Edit with your local development values
nano backend/docker/.env
```

### 4. Start Development Services
```bash
# Start Docker Compose stack
cd backend/docker
docker compose up -d

# Wait for services to be healthy
docker compose ps

# Check logs
docker compose logs -f
```

### 5. Run Database Migrations
```bash
# Migrations run automatically on container startup
# Verify by checking the database
docker compose exec db psql -U postgres -d orbifon_production -c "SELECT * FROM profiles LIMIT 1;"
```

### 6. Start Development Servers
```bash
# Terminal 1: API Server
cd backend/apps/api-server
npm run dev

# Terminal 2: Frontend
cd frontend
npm run dev

# Terminal 3: AI Guardian
cd core-ai/guardian
npm run dev
```

### 7. Access Application
- Frontend: http://localhost:5173
- API: http://localhost:3001
- AI Guardian: http://localhost:8000
- Supabase Studio: http://localhost:3000

---

## Docker Compose Deployment

### Production Deployment with Docker Compose

```bash
# 1. Navigate to backend directory
cd backend/docker

# 2. Copy production environment file
cp .env.production .env

# 3. Edit environment variables
nano .env

# 4. Build images
docker compose build --no-cache

# 5. Start services
docker compose up -d

# 6. Verify all services are running
docker compose ps

# 7. Check logs
docker compose logs -f

# 8. Run health checks
curl http://localhost:8000/health  # API
curl http://localhost:8000/health  # AI Guardian
```

### Scaling with Docker Compose

```bash
# Scale API servers
docker compose up -d --scale orbifon-api=3

# Scale AI Guardian
docker compose up -d --scale orbifon-guardian=2
```

### Backup & Restore

```bash
# Create database backup
docker compose exec db pg_dump -U postgres orbifon_production > backup.sql

# Restore from backup
docker compose exec -T db psql -U postgres orbifon_production < backup.sql

# Backup volumes
docker run --rm -v orbifon_db-config:/data -v $(pwd):/backup \
  alpine tar czf /backup/db-config-backup.tar.gz -C /data .
```

---

## Kubernetes Deployment

### Prerequisites
- Kubernetes cluster 1.27+ (EKS, GKE, or AKS)
- kubectl configured
- Helm 3.12+
- cert-manager for SSL/TLS

### 1. Create Namespace & Secrets
```bash
# Create namespace
kubectl create namespace orbifon

# Create secrets
kubectl create secret generic orbifon-secrets \
  --from-literal=JWT_SECRET='your-secret-key' \
  --from-literal=POSTGRES_PASSWORD='your-password' \
  --from-literal=GROQ_API_KEY='your-groq-key' \
  -n orbifon
```

### 2. Deploy with Kubectl
```bash
# Apply manifests
kubectl apply -f k8s/deployment.yaml

# Verify deployment
kubectl get all -n orbifon

# Check pod status
kubectl get pods -n orbifon -w

# View logs
kubectl logs -n orbifon -l app=orbifon-api -f
```

### 3. Deploy with Helm (Recommended)
```bash
# Add Orbifon Helm repository
helm repo add orbifon https://helm.orbifon.io
helm repo update

# Install Orbifon
helm install orbifon orbifon/orbifon \
  --namespace orbifon \
  --values values.yaml

# Upgrade deployment
helm upgrade orbifon orbifon/orbifon \
  --namespace orbifon \
  --values values.yaml

# Rollback if needed
helm rollback orbifon 1 -n orbifon
```

### 4. Configure Ingress & TLS
```bash
# Install cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Create ClusterIssuer for Let's Encrypt
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@orbifon.yourdomain.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF

# Apply Ingress
kubectl apply -f k8s/ingress.yaml
```

### 5. Monitor Deployment
```bash
# Get service endpoints
kubectl get svc -n orbifon

# Port forward for local access
kubectl port-forward -n orbifon svc/orbifon-api 3001:80

# Monitor resource usage
kubectl top nodes
kubectl top pods -n orbifon
```

---

## Security Hardening

### 1. Network Security
```bash
# Apply network policies
kubectl apply -f k8s/network-policy.yaml

# Verify policies
kubectl get networkpolicies -n orbifon
```

### 2. Pod Security
```bash
# Enable Pod Security Standards
kubectl label namespace orbifon pod-security.kubernetes.io/enforce=restricted

# Verify
kubectl get namespace orbifon --show-labels
```

### 3. RBAC Configuration
```bash
# Create service account
kubectl create serviceaccount orbifon-app -n orbifon

# Create role with minimal permissions
kubectl apply -f k8s/rbac.yaml

# Verify
kubectl get rolebindings -n orbifon
```

### 4. Secrets Management
```bash
# Use external secrets operator
helm repo add external-secrets https://charts.external-secrets.io
helm install external-secrets external-secrets/external-secrets -n external-secrets-system

# Create SecretStore for HashiCorp Vault
kubectl apply -f k8s/secretstore.yaml
```

### 5. SSL/TLS Configuration
```bash
# Verify certificate
kubectl get certificate -n orbifon

# Check certificate details
kubectl describe certificate orbifon-tls -n orbifon

# Renew certificate manually
kubectl delete secret orbifon-tls -n orbifon
kubectl delete certificate orbifon-tls -n orbifon
```

---

## Monitoring & Logging

### 1. Install Prometheus & Grafana
```bash
# Add Prometheus Helm repository
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus
helm install prometheus prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace

# Access Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80
# Default credentials: admin/prom-operator
```

### 2. Configure Application Metrics
```bash
# Metrics are exposed at /metrics endpoint
curl http://localhost:3001/metrics

# Import Grafana dashboards
# Dashboard ID: 3662 (Node Exporter)
# Dashboard ID: 6417 (PostgreSQL)
```

### 3. Centralized Logging with ELK Stack
```bash
# Install Elasticsearch
helm repo add elastic https://helm.elastic.co
helm install elasticsearch elastic/elasticsearch -n logging --create-namespace

# Install Kibana
helm install kibana elastic/kibana -n logging

# Install Filebeat
helm install filebeat elastic/filebeat -n logging
```

### 4. Application Logs
```bash
# View logs in Kubernetes
kubectl logs -n orbifon -l app=orbifon-api -f

# Export logs to file
kubectl logs -n orbifon -l app=orbifon-api --all-containers=true > logs.txt

# Stream logs to Loki
kubectl apply -f k8s/loki-config.yaml
```

---

## Backup & Disaster Recovery

### 1. Database Backups
```bash
# Automated daily backups with Velero
helm repo add velero https://vmware-tanzu.github.io/helm-charts
helm install velero velero/velero -n velero --create-namespace

# Create backup schedule
velero schedule create orbifon-daily --schedule="0 2 * * *"

# List backups
velero backup get

# Restore from backup
velero restore create --from-backup orbifon-daily-20240101
```

### 2. Point-in-Time Recovery
```bash
# PostgreSQL WAL archiving
# Configure in docker-compose.yml or Kubernetes StatefulSet

# Restore to specific point in time
PITR_TIME="2024-01-15 14:30:00"
pg_basebackup -D /path/to/backup -Ft -z -P
```

### 3. Cross-Region Replication
```bash
# Setup PostgreSQL replication
# Primary: orbifon-postgres (primary region)
# Replica: orbifon-postgres-replica (secondary region)

# Monitor replication lag
kubectl exec -n orbifon orbifon-postgres-0 -- \
  psql -U postgres -c "SELECT * FROM pg_stat_replication;"
```

### 4. Disaster Recovery Runbook
```bash
# 1. Assess damage
kubectl get all -n orbifon
kubectl describe nodes

# 2. Restore from backup
velero restore create --from-backup orbifon-daily-20240101

# 3. Verify data integrity
kubectl exec -n orbifon orbifon-postgres-0 -- \
  psql -U postgres -d orbifon_production -c "SELECT COUNT(*) FROM posts;"

# 4. Run health checks
curl http://orbifon-api.orbifon.svc.cluster.local/health

# 5. Notify users
# Send status update via email/SMS
```

---

## Troubleshooting

### Common Issues

#### 1. Database Connection Errors
```bash
# Check PostgreSQL pod status
kubectl get pods -n orbifon -l app=orbifon-postgres

# Check logs
kubectl logs -n orbifon orbifon-postgres-0

# Test connection
kubectl exec -n orbifon orbifon-postgres-0 -- \
  psql -U postgres -c "SELECT 1;"
```

#### 2. API Server Crashes
```bash
# Check pod logs
kubectl logs -n orbifon -l app=orbifon-api --previous

# Check resource limits
kubectl describe pod -n orbifon -l app=orbifon-api

# Increase resources if needed
kubectl set resources deployment orbifon-api \
  -n orbifon \
  --limits=cpu=2000m,memory=2Gi \
  --requests=cpu=500m,memory=512Mi
```

#### 3. High Memory Usage
```bash
# Check memory usage
kubectl top pods -n orbifon

# Check for memory leaks
kubectl exec -n orbifon orbifon-api-xxx -- \
  node --inspect=0.0.0.0:9229 dist/server.js

# Connect debugger and analyze heap
```

#### 4. Network Connectivity Issues
```bash
# Test DNS resolution
kubectl exec -n orbifon orbifon-api-xxx -- \
  nslookup orbifon-postgres.orbifon.svc.cluster.local

# Test network connectivity
kubectl exec -n orbifon orbifon-api-xxx -- \
  curl -v http://orbifon-postgres:5432

# Check network policies
kubectl get networkpolicies -n orbifon
```

---

## Performance Optimization

### 1. Database Optimization
```sql
-- Analyze query performance
EXPLAIN ANALYZE SELECT * FROM posts ORDER BY created_at DESC LIMIT 50;

-- Create indexes
CREATE INDEX idx_posts_created_at ON posts(created_at DESC);
CREATE INDEX idx_posts_author_id ON posts(author_id);

-- Vacuum and analyze
VACUUM ANALYZE;
```

### 2. Caching Strategy
```bash
# Enable Redis caching
kubectl apply -f k8s/redis.yaml

# Configure cache TTL in environment
CACHE_TTL=3600
REDIS_URL=redis://orbifon-redis:6379
```

### 3. CDN Configuration
```bash
# Configure CloudFront for static assets
# Configure image optimization with imgproxy
# Enable gzip compression
```

---

## Maintenance

### Regular Tasks
- Daily: Monitor logs and alerts
- Weekly: Review security logs
- Monthly: Update dependencies
- Quarterly: Penetration testing
- Annually: Disaster recovery drill

### Upgrade Procedure
```bash
# 1. Create backup
velero backup create orbifon-pre-upgrade

# 2. Update application
helm upgrade orbifon orbifon/orbifon --values values.yaml

# 3. Verify deployment
kubectl rollout status deployment/orbifon-api -n orbifon

# 4. Run smoke tests
curl http://orbifon-api.orbifon.svc.cluster.local/health

# 5. Monitor metrics
# Check Grafana dashboards for anomalies
```

---

## Support & Documentation

- **Documentation**: https://docs.orbifon.io
- **Issues**: https://github.com/orbifon/orbifon/issues
- **Security**: security@orbifon.io
- **Community**: https://community.orbifon.io

---

© 2026 Orbifon. All Rights Reserved.
