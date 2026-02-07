# Automated Deployment Script for Aura Task on Minikube
# This script automates the entire deployment process

param(
    [switch]$SkipMinikube,
    [switch]$SkipBuild,
    [string]$Namespace = "aura-task"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Aura Task - Kubernetes Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check prerequisites
Write-Host "[1/9] Checking prerequisites..." -ForegroundColor Yellow

$prerequisites = @("minikube", "kubectl", "helm", "docker")
$missing = @()

foreach ($tool in $prerequisites) {
    if (Get-Command $tool -ErrorAction SilentlyContinue) {
        Write-Host "  ✓ $tool is installed" -ForegroundColor Green
    } else {
        Write-Host "  ❌ $tool is not installed" -ForegroundColor Red
        $missing += $tool
    }
}

if ($missing.Count -gt 0) {
    Write-Host ""
    Write-Host "Missing prerequisites: $($missing -join ', ')" -ForegroundColor Red
    Write-Host "Please install missing tools and try again." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Step 2: Start Minikube
if (-not $SkipMinikube) {
    Write-Host "[2/9] Starting Minikube..." -ForegroundColor Yellow

    $minikubeStatus = minikube status --format='{{.Host}}' 2>$null
    if ($minikubeStatus -eq "Running") {
        Write-Host "  ✓ Minikube is already running" -ForegroundColor Green
    } else {
        Write-Host "  Starting Minikube cluster..." -ForegroundColor Cyan
        minikube start --driver=docker --cpus=4 --memory=8192
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  ❌ Failed to start Minikube" -ForegroundColor Red
            exit 1
        }
        Write-Host "  ✓ Minikube started successfully" -ForegroundColor Green
    }

    Write-Host "  Enabling metrics-server addon..." -ForegroundColor Cyan
    minikube addons enable metrics-server 2>$null
    Write-Host "  ✓ Metrics server enabled" -ForegroundColor Green
} else {
    Write-Host "[2/9] Skipping Minikube start (--SkipMinikube)" -ForegroundColor Yellow
}

Write-Host ""

# Step 3: Configure Docker environment
Write-Host "[3/9] Configuring Docker environment..." -ForegroundColor Yellow
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
Write-Host "  ✓ Docker configured to use Minikube" -ForegroundColor Green
Write-Host ""

# Step 4: Build Docker images
if (-not $SkipBuild) {
    Write-Host "[4/9] Building Docker images..." -ForegroundColor Yellow

    Write-Host "  Building backend image..." -ForegroundColor Cyan
    docker build -f Dockerfile.backend -t aura-task-backend:latest . | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ❌ Failed to build backend image" -ForegroundColor Red
        exit 1
    }
    Write-Host "  ✓ Backend image built" -ForegroundColor Green

    Write-Host "  Building frontend image..." -ForegroundColor Cyan
    docker build -f Dockerfile.frontend -t aura-task-frontend:latest . | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  ❌ Failed to build frontend image" -ForegroundColor Red
        exit 1
    }
    Write-Host "  ✓ Frontend image built" -ForegroundColor Green
} else {
    Write-Host "[4/9] Skipping image build (--SkipBuild)" -ForegroundColor Yellow
}

Write-Host ""

# Step 5: Create namespace
Write-Host "[5/9] Creating namespace..." -ForegroundColor Yellow
$namespaceExists = kubectl get namespace $Namespace 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-Host "  ✓ Namespace '$Namespace' already exists" -ForegroundColor Green
} else {
    kubectl create namespace $Namespace
    Write-Host "  ✓ Namespace '$Namespace' created" -ForegroundColor Green
}

Write-Host ""

# Step 6: Create secrets
Write-Host "[6/9] Creating database credentials secret..." -ForegroundColor Yellow
$secretExists = kubectl get secret db-credentials -n $Namespace 2>$null
if ($LASTEXITCODE -eq 0) {
    Write-Host "  ⚠ Secret 'db-credentials' already exists" -ForegroundColor Yellow
    $response = Read-Host "  Do you want to recreate it? (y/N)"
    if ($response -eq "y" -or $response -eq "Y") {
        kubectl delete secret db-credentials -n $Namespace
        kubectl create secret generic db-credentials `
            --from-literal=POSTGRES_DB=todo_db `
            --from-literal=POSTGRES_USER=postgres `
            --from-literal=POSTGRES_PASSWORD=postgres123 `
            --namespace=$Namespace
        Write-Host "  ✓ Secret recreated" -ForegroundColor Green
    }
} else {
    kubectl create secret generic db-credentials `
        --from-literal=POSTGRES_DB=todo_db `
        --from-literal=POSTGRES_USER=postgres `
        --from-literal=POSTGRES_PASSWORD=postgres123 `
        --namespace=$Namespace
    Write-Host "  ✓ Secret created" -ForegroundColor Green
}

Write-Host ""

# Step 7: Deploy database
Write-Host "[7/9] Deploying database..." -ForegroundColor Yellow
$dbExists = helm list -n $Namespace | Select-String "aura-task-db"
if ($dbExists) {
    Write-Host "  ⚠ Database release already exists" -ForegroundColor Yellow
    $response = Read-Host "  Do you want to upgrade it? (Y/n)"
    if ($response -ne "n" -and $response -ne "N") {
        helm upgrade aura-task-db .\helm\aura-task-db --namespace $Namespace
        Write-Host "  ✓ Database upgraded" -ForegroundColor Green
    }
} else {
    helm install aura-task-db .\helm\aura-task-db --namespace $Namespace
    Write-Host "  ✓ Database deployed" -ForegroundColor Green
}

Write-Host "  Waiting for database to be ready..." -ForegroundColor Cyan
kubectl wait --for=condition=ready pod -l app=aura-task-db --timeout=120s -n $Namespace
Write-Host "  ✓ Database is ready" -ForegroundColor Green

Write-Host ""

# Step 8: Deploy backend
Write-Host "[8/9] Deploying backend..." -ForegroundColor Yellow
$backendExists = helm list -n $Namespace | Select-String "aura-task-backend"
if ($backendExists) {
    Write-Host "  ⚠ Backend release already exists" -ForegroundColor Yellow
    helm upgrade aura-task-backend .\helm\aura-task-backend --namespace $Namespace
    Write-Host "  ✓ Backend upgraded" -ForegroundColor Green
} else {
    helm install aura-task-backend .\helm\aura-task-backend --namespace $Namespace
    Write-Host "  ✓ Backend deployed" -ForegroundColor Green
}

Write-Host "  Waiting for backend to be ready..." -ForegroundColor Cyan
kubectl wait --for=condition=ready pod -l app=aura-task-backend --timeout=120s -n $Namespace
Write-Host "  ✓ Backend is ready" -ForegroundColor Green

Write-Host ""

# Step 9: Deploy frontend
Write-Host "[9/9] Deploying frontend..." -ForegroundColor Yellow
$frontendExists = helm list -n $Namespace | Select-String "aura-task-frontend"
if ($frontendExists) {
    Write-Host "  ⚠ Frontend release already exists" -ForegroundColor Yellow
    helm upgrade aura-task-frontend .\helm\aura-task-frontend --namespace $Namespace
    Write-Host "  ✓ Frontend upgraded" -ForegroundColor Green
} else {
    helm install aura-task-frontend .\helm\aura-task-frontend --namespace $Namespace
    Write-Host "  ✓ Frontend deployed" -ForegroundColor Green
}

Write-Host "  Waiting for frontend to be ready..." -ForegroundColor Cyan
kubectl wait --for=condition=ready pod -l app=aura-task-frontend --timeout=120s -n $Namespace
Write-Host "  ✓ Frontend is ready" -ForegroundColor Green

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Display deployment status
Write-Host "Deployment Status:" -ForegroundColor Yellow
kubectl get all -n $Namespace

Write-Host ""
Write-Host "Access the application:" -ForegroundColor Yellow
$minikubeIp = minikube ip
$nodePort = kubectl get svc aura-task-frontend -n $Namespace -o jsonpath='{.spec.ports[0].nodePort}'
Write-Host "  URL: http://${minikubeIp}:${nodePort}" -ForegroundColor Cyan
Write-Host ""
Write-Host "Or run: minikube service aura-task-frontend -n $Namespace" -ForegroundColor Cyan
Write-Host ""

Write-Host "Useful commands:" -ForegroundColor Yellow
Write-Host "  View logs:    kubectl logs -f deployment/aura-task-frontend -n $Namespace" -ForegroundColor Cyan
Write-Host "  Scale up:     kubectl scale deployment aura-task-frontend --replicas=3 -n $Namespace" -ForegroundColor Cyan
Write-Host "  Get pods:     kubectl get pods -n $Namespace" -ForegroundColor Cyan
Write-Host "  Uninstall:    helm uninstall aura-task-frontend aura-task-backend aura-task-db -n $Namespace" -ForegroundColor Cyan
Write-Host ""

# Ask if user wants to open in browser
$openBrowser = Read-Host "Open application in browser? (Y/n)"
if ($openBrowser -ne "n" -and $openBrowser -ne "N") {
    minikube service aura-task-frontend -n $Namespace
}
