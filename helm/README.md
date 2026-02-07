# Helm Charts for Aura Task Application

This directory contains Helm charts for deploying the Aura Task Todo Chatbot application to Kubernetes.

## Charts Overview

### 1. aura-task-db (Database)
- **Type:** StatefulSet
- **Image:** postgres:15-alpine
- **Service:** ClusterIP (Headless)
- **Storage:** Persistent Volume (1Gi)
- **Replicas:** 1

### 2. aura-task-backend (API Server)
- **Type:** Deployment
- **Image:** aura-task-backend:latest
- **Service:** ClusterIP
- **Port:** 8000
- **Replicas:** 1 (configurable)

### 3. aura-task-frontend (Web UI)
- **Type:** Deployment
- **Image:** aura-task-frontend:latest
- **Service:** NodePort (30000)
- **Port:** 3000
- **Replicas:** 2 (configurable)

## Prerequisites

1. Kubernetes cluster (Minikube for local development)
2. Helm 3.x installed
3. kubectl configured to access the cluster
4. Docker images built and available

## Installation Order

**Important:** Deploy in this order due to dependencies:

1. Database (db) - Must be ready first
2. Backend (backend) - Depends on database
3. Frontend (frontend) - Depends on backend

## Quick Install

```bash
# Create namespace
kubectl create namespace aura-task

# Create database credentials secret
kubectl create secret generic db-credentials \
  --from-literal=POSTGRES_DB=todo_db \
  --from-literal=POSTGRES_USER=postgres \
  --from-literal=POSTGRES_PASSWORD=postgres123 \
  --namespace=aura-task

# Install database
helm install aura-task-db ./aura-task-db --namespace aura-task

# Wait for database to be ready
kubectl wait --for=condition=ready pod -l app=aura-task-db --timeout=120s -n aura-task

# Install backend
helm install aura-task-backend ./aura-task-backend --namespace aura-task

# Install frontend
helm install aura-task-frontend ./aura-task-frontend --namespace aura-task
```

## Configuration

Each chart can be customized by modifying `values.yaml` or using `--set` flags.

### Backend Configuration

```bash
# Change replica count
helm install aura-task-backend ./aura-task-backend \
  --set replicaCount=2 \
  --namespace aura-task

# Change resource limits
helm install aura-task-backend ./aura-task-backend \
  --set resources.limits.memory=1Gi \
  --set resources.limits.cpu=1000m \
  --namespace aura-task

# Use different image
helm install aura-task-backend ./aura-task-backend \
  --set image.tag=v2.0.0 \
  --namespace aura-task
```

### Frontend Configuration

```bash
# Change replica count
helm install aura-task-frontend ./aura-task-frontend \
  --set replicaCount=3 \
  --namespace aura-task

# Change NodePort
helm install aura-task-frontend ./aura-task-frontend \
  --set service.nodePort=30001 \
  --namespace aura-task

# Change backend API URL
helm install aura-task-frontend ./aura-task-frontend \
  --set env.NEXT_PUBLIC_API_URL=http://custom-backend:8000 \
  --namespace aura-task
```

### Database Configuration

```bash
# Change storage size
helm install aura-task-db ./aura-task-db \
  --set persistence.size=5Gi \
  --namespace aura-task

# Disable persistence (use emptyDir)
helm install aura-task-db ./aura-task-db \
  --set persistence.enabled=false \
  --namespace aura-task
```

## Upgrading

```bash
# Upgrade backend with new image
helm upgrade aura-task-backend ./aura-task-backend \
  --set image.tag=v2.0.0 \
  --namespace aura-task

# Upgrade frontend with more replicas
helm upgrade aura-task-frontend ./aura-task-frontend \
  --set replicaCount=4 \
  --namespace aura-task
```

## Rollback

```bash
# View release history
helm history aura-task-backend -n aura-task

# Rollback to previous version
helm rollback aura-task-backend -n aura-task

# Rollback to specific revision
helm rollback aura-task-backend 2 -n aura-task
```

## Validation

```bash
# Validate chart syntax
helm lint ./aura-task-backend
helm lint ./aura-task-frontend
helm lint ./aura-task-db

# Dry-run installation
helm install aura-task-backend ./aura-task-backend \
  --dry-run --debug \
  --namespace aura-task

# Template rendering (see generated YAML)
helm template aura-task-backend ./aura-task-backend
```

## Uninstallation

```bash
# Uninstall individual charts
helm uninstall aura-task-frontend -n aura-task
helm uninstall aura-task-backend -n aura-task
helm uninstall aura-task-db -n aura-task

# Delete namespace (removes everything)
kubectl delete namespace aura-task
```

## Chart Structure

```
<chart-name>/
├── Chart.yaml           # Chart metadata (name, version, description)
├── values.yaml          # Default configuration values
└── templates/
    ├── deployment.yaml  # Deployment or StatefulSet
    ├── service.yaml     # Service definition
    ├── hpa.yaml         # Horizontal Pod Autoscaler (optional)
    └── _helpers.tpl     # Template helper functions
```

## Important Notes

### Database Persistence
- The database uses a PersistentVolumeClaim (PVC) to store data
- Data persists across pod restarts and deletions
- To delete data, you must manually delete the PVC:
  ```bash
  kubectl delete pvc data-aura-task-db-0 -n aura-task
  ```

### Service Types
- **ClusterIP:** Only accessible within the cluster (backend, database)
- **NodePort:** Accessible from outside the cluster on a specific port (frontend)
- **LoadBalancer:** For production, consider using LoadBalancer or Ingress

### Resource Limits
- All charts have resource requests and limits defined
- Adjust based on your workload:
  - `requests`: Guaranteed resources
  - `limits`: Maximum allowed resources

### Health Checks
- All charts include liveness and readiness probes
- Kubernetes automatically restarts unhealthy pods
- Adjust probe timings in `values.yaml` if needed

## Troubleshooting

### Chart fails to install
```bash
# Check Helm release status
helm status aura-task-backend -n aura-task

# View Helm release notes
helm get notes aura-task-backend -n aura-task

# View generated manifests
helm get manifest aura-task-backend -n aura-task
```

### Pod won't start
```bash
# Describe the pod
kubectl describe pod <pod-name> -n aura-task

# Check pod events
kubectl get events -n aura-task --sort-by='.lastTimestamp'
```

### Image pull errors
Make sure images are built in Minikube's Docker environment:
```bash
# Configure Docker to use Minikube
eval $(minikube docker-env)

# Rebuild images
docker build -f Dockerfile.backend -t aura-task-backend:latest .
docker build -f Dockerfile.frontend -t aura-task-frontend:latest .
```

## Best Practices

1. **Use specific image tags** in production (not `latest`)
2. **Set resource requests/limits** to prevent resource contention
3. **Enable autoscaling** for production workloads
4. **Use Secrets** for sensitive data (already configured)
5. **Implement health checks** (already configured)
6. **Use Ingress** instead of NodePort for production
7. **Monitor with Prometheus/Grafana** for observability
8. **Backup database** regularly using PVC snapshots

## Additional Resources

- [Helm Documentation](https://helm.sh/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Chart Best Practices](https://helm.sh/docs/chart_best_practices/)
- [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) - Full deployment guide
- [QUICK_START.md](../QUICK_START.md) - Quick reference guide
