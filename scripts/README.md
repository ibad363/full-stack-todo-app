# Deployment Scripts

This directory contains automation scripts for deploying and validating the Aura Task application on Kubernetes.

## Available Scripts

### 1. validate-charts.ps1 (Windows)
Validates all Helm charts before deployment.

**Usage:**
```powershell
.\scripts\validate-charts.ps1
```

**What it checks:**
- Helm chart linting
- Template rendering validation
- File structure verification
- Prerequisites (helm, kubectl, minikube, docker)

**Exit codes:**
- 0: All validations passed
- 1: One or more validations failed

---

### 2. validate-charts.sh (Linux/Mac)
Linux/Mac version of the validation script.

**Usage:**
```bash
chmod +x ./scripts/validate-charts.sh
./scripts/validate-charts.sh
```

**Features:**
- Same validation as PowerShell version
- Color-coded output
- Detailed error messages

---

### 3. deploy-to-minikube.ps1 (Windows)
Automated deployment script that handles the entire deployment process.

**Usage:**
```powershell
# Full deployment (recommended for first time)
.\scripts\deploy-to-minikube.ps1

# Skip Minikube start (if already running)
.\scripts\deploy-to-minikube.ps1 -SkipMinikube

# Skip image build (if images already built)
.\scripts\deploy-to-minikube.ps1 -SkipBuild

# Use custom namespace
.\scripts\deploy-to-minikube.ps1 -Namespace "my-app"

# Combine flags
.\scripts\deploy-to-minikube.ps1 -SkipMinikube -SkipBuild
```

**What it does:**
1. ✅ Checks prerequisites (minikube, kubectl, helm, docker)
2. ✅ Starts Minikube (if not running)
3. ✅ Configures Docker environment for Minikube
4. ✅ Builds Docker images
5. ✅ Creates Kubernetes namespace
6. ✅ Creates database credentials secret
7. ✅ Deploys database with Helm
8. ✅ Deploys backend with Helm
9. ✅ Deploys frontend with Helm
10. ✅ Displays access information

**Parameters:**
- `-SkipMinikube`: Skip Minikube start (useful if already running)
- `-SkipBuild`: Skip Docker image build (useful for redeploy)
- `-Namespace`: Specify custom namespace (default: "aura-task")

**Example output:**
```
========================================
Aura Task - Kubernetes Deployment
========================================

[1/9] Checking prerequisites...
  ✓ minikube is installed
  ✓ kubectl is installed
  ✓ helm is installed
  ✓ docker is installed

[2/9] Starting Minikube...
  ✓ Minikube started successfully
  ✓ Metrics server enabled

...

========================================
Deployment Complete!
========================================

Access the application:
  URL: http://192.168.49.2:30000

Or run: minikube service aura-task-frontend -n aura-task
```

---

## Prerequisites

All scripts require:
- **Minikube** - Local Kubernetes cluster
- **kubectl** - Kubernetes CLI
- **Helm** - Package manager for Kubernetes
- **Docker** - Container runtime

### Installation (Windows)

Using Chocolatey:
```powershell
choco install minikube
choco install kubernetes-helm
choco install kubernetes-cli
# Docker Desktop from docker.com
```

### Installation (Linux/Mac)

```bash
# Minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Docker
sudo apt-get update && sudo apt-get install docker.io
```

---

## Workflow

### First-time Deployment

1. **Validate charts:**
   ```powershell
   .\scripts\validate-charts.ps1
   ```

2. **Deploy everything:**
   ```powershell
   .\scripts\deploy-to-minikube.ps1
   ```

3. **Access application:**
   - The script will display the URL
   - Or run: `minikube service aura-task-frontend -n aura-task`

### Redeployment

If Minikube is already running and images are built:
```powershell
.\scripts\deploy-to-minikube.ps1 -SkipMinikube -SkipBuild
```

### Update After Code Changes

1. **Rebuild images:**
   ```powershell
   & minikube -p minikube docker-env --shell powershell | Invoke-Expression
   docker build -f Dockerfile.backend -t aura-task-backend:latest .
   docker build -f Dockerfile.frontend -t aura-task-frontend:latest .
   ```

2. **Upgrade releases:**
   ```powershell
   helm upgrade aura-task-backend .\helm\aura-task-backend -n aura-task
   helm upgrade aura-task-frontend .\helm\aura-task-frontend -n aura-task
   ```

   Or use the deployment script:
   ```powershell
   .\scripts\deploy-to-minikube.ps1 -SkipMinikube
   ```

---

## Troubleshooting

### Script Execution Policy (Windows)

If you get an execution policy error:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Permission Denied (Linux/Mac)

Make scripts executable:
```bash
chmod +x ./scripts/*.sh
```

### Docker Environment Not Configured

If images aren't found after deployment:
```powershell
& minikube -p minikube docker-env --shell powershell | Invoke-Expression
```

Then rebuild images.

### Minikube Not Starting

1. Check Docker Desktop is running
2. Try deleting and recreating:
   ```powershell
   minikube delete
   minikube start --driver=docker --cpus=4 --memory=8192
   ```

### Helm Release Already Exists

The deployment script handles this automatically by upgrading existing releases. If you want a fresh start:
```powershell
helm uninstall aura-task-frontend aura-task-backend aura-task-db -n aura-task
kubectl delete namespace aura-task
```

Then run the deployment script again.

---

## Manual Deployment

If you prefer manual steps, see:
- [QUICK_START.md](../QUICK_START.md) - Quick reference
- [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) - Detailed guide

---

## Script Maintenance

### Modifying deploy-to-minikube.ps1

The script is designed to be idempotent - you can run it multiple times safely. It will:
- Skip starting Minikube if already running
- Upgrade existing Helm releases instead of failing
- Prompt before recreating secrets

### Adding New Scripts

When adding new scripts:
1. Add documentation to this README
2. Follow the existing naming convention
3. Include error handling
4. Provide colored output for better UX
5. Make scripts idempotent when possible

---

## Additional Resources

- [Helm Documentation](https://helm.sh/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [kubectl Cheat Sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)
- [Docker Documentation](https://docs.docker.com/)

---

## Support

For issues or questions:
1. Check [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) troubleshooting section
2. Run validation script to identify issues
3. Check Helm chart values in `helm/*/values.yaml`
4. View pod logs: `kubectl logs <pod-name> -n aura-task`
