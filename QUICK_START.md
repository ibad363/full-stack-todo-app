# Quick Start - Kubernetes Deployment

This is a quick reference guide for deploying the Aura Task application to Minikube. For detailed explanations, see [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md).

## Prerequisites Check

```bash
# Check if tools are installed
minikube version
helm version
kubectl version --client
docker --version
```

## Deploy in 5 Minutes ⚡

### 1. Start Minikube

```bash
minikube start --driver=docker --cpus=4 --memory=8192
minikube addons enable metrics-server
```

### 2. Configure Docker for Minikube

**PowerShell:**
```powershell
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
```

**Command Prompt:**
```cmd
@FOR /f "tokens=*" %i IN ('minikube -p minikube docker-env --shell cmd') DO @%i
```

### 3. Build Images

```bash
docker build -f Dockerfile.backend -t aura-task-backend:latest .
docker build -f Dockerfile.frontend -t aura-task-frontend:latest .
```

### 4. Create Namespace & Secret

```bash
kubectl create namespace aura-task
kubectl create secret generic db-credentials \
  --from-literal=POSTGRES_DB=todo_db \
  --from-literal=POSTGRES_USER=postgres \
  --from-literal=POSTGRES_PASSWORD=postgres123 \
  --namespace=aura-task
```

### 5. Deploy with Helm

```bash
# Deploy database
helm install aura-task-db ./helm/aura-task-db --namespace aura-task

# Wait for database
kubectl wait --for=condition=ready pod -l app=aura-task-db --timeout=120s -n aura-task

# Deploy backend
helm install aura-task-backend ./helm/aura-task-backend --namespace aura-task

# Deploy frontend
helm install aura-task-frontend ./helm/aura-task-frontend --namespace aura-task
```

### 6. Access Application

```bash
# Get access URL
minikube service aura-task-frontend -n aura-task --url

# Or open in browser directly
minikube service aura-task-frontend -n aura-task
```

## Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n aura-task

# Check services
kubectl get svc -n aura-task

# View logs
kubectl logs -f deployment/aura-task-frontend -n aura-task
kubectl logs -f deployment/aura-task-backend -n aura-task
```

## Common kubectl-ai Commands

```bash
# Scale frontend to 3 replicas
kubectl-ai "scale the frontend deployment to 3 replicas in aura-task namespace"

# Check pod health
kubectl-ai "show me all pods that are not running in aura-task namespace"

# Debug backend issues
kubectl-ai "why is the backend pod restarting?"

# Get resource usage
kubectl-ai "show CPU and memory usage for all pods in aura-task"
```

## Common kagent Commands

```bash
# Analyze cluster health
kagent analyze cluster --namespace aura-task

# Get optimization suggestions
kagent optimize --namespace aura-task

# Security audit
kagent security-audit --namespace aura-task

# Performance analysis
kagent performance --namespace aura-task
```

## Troubleshooting

### Pod won't start
```bash
kubectl describe pod <pod-name> -n aura-task
kubectl logs <pod-name> -n aura-task
```

### Can't access frontend
```bash
# Check NodePort
kubectl get svc aura-task-frontend -n aura-task

# Get Minikube IP
minikube ip

# Access at: http://<minikube-ip>:30000
```

### Database connection issues
```bash
# Test database connection
kubectl exec -it aura-task-db-0 -n aura-task -- psql -U postgres -d todo_db
```

## Update Deployment

```bash
# Update backend image
helm upgrade aura-task-backend ./helm/aura-task-backend \
  --set image.tag=v2.0.0 \
  --namespace aura-task

# Rollback if needed
helm rollback aura-task-backend -n aura-task
```

## Cleanup

```bash
# Uninstall all
helm uninstall aura-task-frontend -n aura-task
helm uninstall aura-task-backend -n aura-task
helm uninstall aura-task-db -n aura-task

# Delete namespace
kubectl delete namespace aura-task

# Stop Minikube
minikube stop
```

## Helm Chart Structure

```
helm/
├── aura-task-backend/
│   ├── Chart.yaml          # Chart metadata
│   ├── values.yaml         # Default configuration
│   └── templates/
│       ├── deployment.yaml # Backend deployment (1 replica, ClusterIP)
│       ├── service.yaml    # ClusterIP service on port 8000
│       ├── hpa.yaml        # Horizontal Pod Autoscaler
│       └── _helpers.tpl    # Template helpers
│
├── aura-task-frontend/
│   ├── Chart.yaml          # Chart metadata
│   ├── values.yaml         # Default configuration
│   └── templates/
│       ├── deployment.yaml # Frontend deployment (2 replicas, NodePort)
│       ├── service.yaml    # NodePort service on port 30000
│       ├── hpa.yaml        # Horizontal Pod Autoscaler
│       └── _helpers.tpl    # Template helpers
│
└── aura-task-db/
    ├── Chart.yaml          # Chart metadata
    ├── values.yaml         # Default configuration
    └── templates/
        ├── statefulset.yaml # PostgreSQL StatefulSet with PVC
        ├── service.yaml    # Headless ClusterIP service
        └── _helpers.tpl    # Template helpers
```

## Key Configuration Values

### Backend (helm/aura-task-backend/values.yaml)
- `replicaCount: 1` - Number of backend pods
- `service.type: ClusterIP` - Internal service only
- `service.port: 8000` - Backend API port
- `resources.limits.memory: 512Mi` - Max memory per pod

### Frontend (helm/aura-task-frontend/values.yaml)
- `replicaCount: 2` - Number of frontend pods
- `service.type: NodePort` - External access
- `service.nodePort: 30000` - External port
- `resources.limits.memory: 512Mi` - Max memory per pod

### Database (helm/aura-task-db/values.yaml)
- `persistence.enabled: true` - Persistent storage
- `persistence.size: 1Gi` - Storage size
- `service.type: ClusterIP` - Internal service only

## Next Steps

1. Enable auto-scaling:
   ```bash
   kubectl autoscale deployment aura-task-backend --cpu-percent=70 --min=1 --max=5 -n aura-task
   ```

2. Set up monitoring:
   ```bash
   kubectl top pods -n aura-task
   kubectl top nodes
   ```

3. Configure Ingress for production-like routing

4. Implement CI/CD pipeline for automated deployments

For detailed information, see [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md).
