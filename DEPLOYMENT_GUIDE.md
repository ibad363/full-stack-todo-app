# Kubernetes Deployment Guide - Aura Task Application

This guide walks you through deploying the Aura Task Todo Chatbot application to a local Kubernetes cluster using Minikube, Helm, kubectl-ai, and kagent.

## Prerequisites

- Docker Desktop installed and running
- Minikube installed (`choco install minikube` on Windows)
- Helm installed (`choco install kubernetes-helm`)
- kubectl installed (comes with Docker Desktop)
- kubectl-ai plugin (optional, for AI-powered operations)
- kagent (optional, for cluster analysis)

## Architecture Overview

```
┌─────────────────────────────────────────────────┐
│           Minikube Cluster (Local)              │
│                                                 │
│  ┌─────────────────┐      ┌─────────────────┐ │
│  │   Frontend      │      │    Backend      │ │
│  │   (2 replicas)  │─────▶│   (1 replica)   │ │
│  │   NodePort      │      │   ClusterIP     │ │
│  │   Port: 30000   │      │   Port: 8000    │ │
│  └─────────────────┘      └─────────────────┘ │
│                                    │           │
│                           ┌────────▼────────┐  │
│                           │   PostgreSQL    │  │
│                           │   (StatefulSet) │  │
│                           │   Port: 5432    │  │
│                           └─────────────────┘  │
└─────────────────────────────────────────────────┘
```

## Step-by-Step Deployment

### Step 1: Start Minikube

Start your local Kubernetes cluster with sufficient resources:

```bash
# Start Minikube with Docker driver
minikube start --driver=docker --cpus=4 --memory=8192

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server

# Verify cluster is running
kubectl cluster-info
kubectl get nodes
```

**What this does:** Creates a local Kubernetes cluster inside Docker, allocates 4 CPUs and 8GB RAM, and enables monitoring tools.

### Step 2: Configure Docker Environment

Point your Docker CLI to Minikube's Docker daemon (so images are available inside the cluster):

```bash
# Windows PowerShell
& minikube -p minikube docker-env --shell powershell | Invoke-Expression

# Or for Command Prompt
@FOR /f "tokens=*" %i IN ('minikube -p minikube docker-env --shell cmd') DO @%i

# Verify
docker ps
```

**What this does:** Configures your terminal to use Minikube's Docker daemon, so when you build images, they're directly available in the cluster without needing a registry.

### Step 3: Build Docker Images in Minikube

Build your application images inside Minikube's Docker environment:

```bash
# Build backend image
docker build -f Dockerfile.backend -t aura-task-backend:latest .

# Build frontend image
docker build -f Dockerfile.frontend -t aura-task-frontend:latest .

# Verify images are available
docker images | grep aura-task
```

**What this does:** Creates Docker images that Minikube can directly use without pulling from a remote registry.

### Step 4: Create Kubernetes Namespace

Create a dedicated namespace for your application:

```bash
kubectl create namespace aura-task

# Set as default context (optional)
kubectl config set-context --current --namespace=aura-task
```

**What this does:** Creates an isolated environment within Kubernetes for your application resources.

### Step 5: Create Database Secrets

Store sensitive database credentials securely:

```bash
kubectl create secret generic db-credentials \
  --from-literal=POSTGRES_DB=todo_db \
  --from-literal=POSTGRES_USER=postgres \
  --from-literal=POSTGRES_PASSWORD=postgres123 \
  --namespace=aura-task
```

**What this does:** Creates a Kubernetes Secret to securely store database credentials (encrypted at rest).

### Step 6: Install Database with Helm

Deploy PostgreSQL database:

```bash
cd helm/aura-task-db
helm install aura-task-db . --namespace aura-task

# Wait for database to be ready
kubectl wait --for=condition=ready pod -l app=aura-task-db --timeout=120s -n aura-task
```

**What this does:** Deploys PostgreSQL as a StatefulSet (preserves data across restarts) with persistent storage.

### Step 7: Install Backend with Helm

Deploy the FastAPI backend:

```bash
cd helm/aura-task-backend
helm install aura-task-backend . --namespace aura-task

# Wait for backend to be ready
kubectl wait --for=condition=ready pod -l app=aura-task-backend --timeout=120s -n aura-task
```

**What this does:** Deploys 1 replica of the backend with ClusterIP service (only accessible within the cluster).

### Step 8: Install Frontend with Helm

Deploy the Next.js frontend:

```bash
cd helm/aura-task-frontend
helm install aura-task-frontend . --namespace aura-task

# Wait for frontend to be ready
kubectl wait --for=condition=ready pod -l app=aura-task-frontend --timeout=120s -n aura-task
```

**What this does:** Deploys 2 replicas of the frontend with NodePort service (accessible from your host machine).

### Step 9: Verify Deployment

Check all resources are running:

```bash
# Check all pods
kubectl get pods -n aura-task

# Check services
kubectl get svc -n aura-task

# Check deployments
kubectl get deployments -n aura-task

# Get detailed status
kubectl get all -n aura-task
```

**Expected output:**
- 2 frontend pods (Running)
- 1 backend pod (Running)
- 1 database pod (Running)
- 3 services (frontend NodePort, backend ClusterIP, db ClusterIP)

### Step 10: Access the Application

Get the frontend URL:

```bash
# Get Minikube IP
minikube ip

# Get NodePort
kubectl get svc aura-task-frontend -n aura-task -o jsonpath='{.spec.ports[0].nodePort}'

# Or use minikube service command to open in browser
minikube service aura-task-frontend -n aura-task
```

Access the application at: `http://<minikube-ip>:30000`

**What this does:** NodePort exposes the frontend on a high port (30000-32767 range) accessible from your host machine.

---

## Using kubectl-ai for Operations

`kubectl-ai` is an AI-powered kubectl plugin that helps with cluster operations using natural language.

### Installation

```bash
# Install kubectl-ai (requires Python)
pip install kubectl-ai

# Or using pipx
pipx install kubectl-ai
```

### Example Commands

#### 1. Deploying Resources

```bash
# Deploy using natural language
kubectl-ai "deploy the backend service with 2 replicas"

# Scale deployment
kubectl-ai "scale the frontend deployment to 3 replicas in aura-task namespace"

# Update image
kubectl-ai "update the backend deployment to use image aura-task-backend:v2"
```

**What this does:** Translates natural language to kubectl commands and executes them.

#### 2. Debugging Pods

```bash
# Find problematic pods
kubectl-ai "show me all pods that are not running in aura-task namespace"

# Check pod logs
kubectl-ai "get logs from the backend pod that crashed"

# Describe pod issues
kubectl-ai "why is the frontend pod restarting?"

# Get events
kubectl-ai "show me recent events in aura-task namespace"
```

**What this does:** AI analyzes cluster state and suggests debugging steps.

#### 3. Scaling Operations

```bash
# Auto-scale based on metrics
kubectl-ai "create horizontal pod autoscaler for backend with min 1 max 5 replicas based on CPU 70%"

# Manual scaling
kubectl-ai "scale down frontend to 1 replica"

# Check resource usage
kubectl-ai "show CPU and memory usage for all pods in aura-task"
```

**What this does:** Manages pod replicas based on your requirements or metrics.

#### 4. Troubleshooting

```bash
# Network issues
kubectl-ai "test if frontend can reach backend service"

# Resource constraints
kubectl-ai "check if any pods are being OOMKilled in aura-task"

# Configuration issues
kubectl-ai "verify all environment variables in backend deployment"
```

---

## Using kagent for Cluster Analysis

`kagent` is an AI agent for Kubernetes cluster health monitoring and optimization.

### Installation

```bash
# Install kagent (example - adjust based on actual installation method)
npm install -g kagent
# or
pip install kagent
```

### Example Commands

#### 1. Cluster Health Analysis

```bash
# Overall cluster health check
kagent analyze cluster --namespace aura-task

# Check resource utilization
kagent health-check --verbose

# Identify bottlenecks
kagent diagnose --namespace aura-task
```

**Sample Output:**
```
✓ Cluster Status: Healthy
⚠ Warnings:
  - Frontend pods using 85% memory limit
  - No resource limits set on backend deployment

📊 Resource Usage:
  - CPU: 45% of allocated
  - Memory: 72% of allocated
  - Storage: 35% of allocated
```

#### 2. Resource Optimization Suggestions

```bash
# Get optimization recommendations
kagent optimize --namespace aura-task

# Cost analysis
kagent analyze costs --namespace aura-task

# Right-sizing suggestions
kagent suggest resources --deployment aura-task-backend
```

**Sample Output:**
```
💡 Optimization Suggestions:

1. Backend Deployment:
   - Current: No limits set
   - Recommended:
     - CPU: request 100m, limit 500m
     - Memory: request 256Mi, limit 512Mi
   - Impact: Prevent resource contention

2. Frontend Deployment:
   - Current: 2 replicas with 512Mi memory
   - Recommended: 3 replicas with 384Mi memory each
   - Impact: Better load distribution, lower per-pod overhead

3. Database:
   - Consider enabling PVC expansion
   - Current storage: 1Gi (80% used)
   - Recommended: Expand to 2Gi
```

#### 3. Performance Analysis

```bash
# Analyze application performance
kagent performance --namespace aura-task

# Check pod response times
kagent metrics --service aura-task-backend

# Network latency analysis
kagent network-analysis --namespace aura-task
```

#### 4. Security Audit

```bash
# Security scan
kagent security-audit --namespace aura-task

# Check for misconfigurations
kagent validate-security --all-namespaces

# Compliance check
kagent compliance-check --standard cis
```

**Sample Output:**
```
🔒 Security Audit Results:

✓ Passed:
  - No privileged containers
  - Network policies enabled
  - RBAC configured

⚠ Warnings:
  - Secrets not encrypted at rest (enable encryption provider)
  - Some containers running as root
  - Missing security context constraints

❌ Critical:
  - None
```

---

## Monitoring and Maintenance

### Check Application Logs

```bash
# Frontend logs
kubectl logs -f deployment/aura-task-frontend -n aura-task

# Backend logs
kubectl logs -f deployment/aura-task-backend -n aura-task

# Database logs
kubectl logs -f statefulset/aura-task-db -n aura-task

# All logs with kubectl-ai
kubectl-ai "show me all error logs from the last hour in aura-task namespace"
```

### Update Deployments

```bash
# Update backend image
helm upgrade aura-task-backend ./helm/aura-task-backend \
  --set image.tag=v2.0.0 \
  --namespace aura-task

# Update frontend replicas
helm upgrade aura-task-frontend ./helm/aura-task-frontend \
  --set replicaCount=3 \
  --namespace aura-task

# Rollback if needed
helm rollback aura-task-backend -n aura-task
```

### Scale Applications

```bash
# Manual scaling
kubectl scale deployment aura-task-frontend --replicas=4 -n aura-task

# Using kubectl-ai
kubectl-ai "scale frontend to 4 replicas and backend to 2 replicas in aura-task"

# Auto-scaling (HPA)
kubectl autoscale deployment aura-task-backend \
  --cpu-percent=70 \
  --min=1 \
  --max=5 \
  -n aura-task
```

---

## Troubleshooting Common Issues

### Pod Won't Start

```bash
# Using kubectl
kubectl describe pod <pod-name> -n aura-task
kubectl logs <pod-name> -n aura-task

# Using kubectl-ai
kubectl-ai "why won't the backend pod start?"
kubectl-ai "describe events for failed pods in aura-task"

# Using kagent
kagent diagnose pod <pod-name> --namespace aura-task
```

### Service Not Accessible

```bash
# Check service endpoints
kubectl get endpoints -n aura-task

# Test connectivity
kubectl run test-pod --image=busybox -n aura-task -- sleep 3600
kubectl exec -it test-pod -n aura-task -- wget -O- http://aura-task-backend:8000/health

# Using kubectl-ai
kubectl-ai "test network connectivity between frontend and backend"
```

### Database Connection Issues

```bash
# Check database pod
kubectl exec -it aura-task-db-0 -n aura-task -- psql -U postgres -d todo_db

# Check secrets
kubectl get secret db-credentials -n aura-task -o yaml

# Using kagent
kagent analyze connectivity --from backend --to database --namespace aura-task
```

---

## Cleanup

### Uninstall Application

```bash
# Uninstall Helm releases
helm uninstall aura-task-frontend -n aura-task
helm uninstall aura-task-backend -n aura-task
helm uninstall aura-task-db -n aura-task

# Delete namespace
kubectl delete namespace aura-task

# Stop Minikube
minikube stop

# Delete Minikube cluster (if needed)
minikube delete
```

---

## Summary

You've successfully deployed a full-stack application to Kubernetes with:

✅ **Database**: PostgreSQL with persistent storage
✅ **Backend**: FastAPI with 1 replica (ClusterIP service)
✅ **Frontend**: Next.js with 2 replicas (NodePort service)
✅ **Helm Charts**: Reproducible, version-controlled deployments
✅ **kubectl-ai**: AI-powered cluster operations
✅ **kagent**: Intelligent cluster analysis and optimization

### Key Concepts Learned

1. **Helm Charts**: Package Kubernetes resources for easy deployment and upgrades
2. **Service Types**:
   - ClusterIP: Internal cluster communication
   - NodePort: External access through node ports
3. **Replicas**: Multiple pod instances for high availability
4. **Secrets**: Secure credential management
5. **Namespaces**: Resource isolation and organization
6. **kubectl-ai**: Natural language Kubernetes operations
7. **kagent**: AI-powered cluster health and optimization

### Next Steps

- Set up Ingress for production-like routing
- Implement monitoring with Prometheus and Grafana
- Add CI/CD pipeline for automated deployments
- Configure horizontal pod autoscaling
- Implement backup strategies for database
- Set up alerting with kagent recommendations
