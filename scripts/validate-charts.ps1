# Helm Charts Validation Script for Windows PowerShell
# This script validates all Helm charts before deployment

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Helm Charts Validation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$ErrorCount = 0
$SuccessCount = 0

# Check if helm is installed
Write-Host "Checking prerequisites..." -ForegroundColor Yellow
if (Get-Command helm -ErrorAction SilentlyContinue) {
    Write-Host "✓ Helm is installed" -ForegroundColor Green
    helm version --short
    $SuccessCount++
} else {
    Write-Host "❌ Helm is not installed" -ForegroundColor Red
    Write-Host "Install: choco install kubernetes-helm" -ForegroundColor Yellow
    $ErrorCount++
}

Write-Host ""

# Chart directories
$Charts = @(
    "helm\aura-task-db",
    "helm\aura-task-backend",
    "helm\aura-task-frontend"
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Linting Helm Charts" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Lint each chart
foreach ($Chart in $Charts) {
    Write-Host "Linting $Chart..." -ForegroundColor Yellow

    $LintResult = helm lint $Chart 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ $Chart passed linting" -ForegroundColor Green
        $SuccessCount++
    } else {
        Write-Host "❌ $Chart failed linting" -ForegroundColor Red
        Write-Host $LintResult -ForegroundColor Red
        $ErrorCount++
    }
    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Validating Chart Templates" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Validate templates can be rendered
foreach ($Chart in $Charts) {
    Write-Host "Validating templates for $Chart..." -ForegroundColor Yellow

    $TemplateResult = helm template test $Chart 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ $Chart templates are valid" -ForegroundColor Green
        $SuccessCount++
    } else {
        Write-Host "❌ $Chart templates are invalid" -ForegroundColor Red
        Write-Host $TemplateResult -ForegroundColor Red
        $ErrorCount++
    }
    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Checking Chart Structure" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check required files exist
foreach ($Chart in $Charts) {
    Write-Host "Checking structure of $Chart..." -ForegroundColor Yellow

    # Check Chart.yaml
    if (Test-Path "$Chart\Chart.yaml") {
        Write-Host "✓ Chart.yaml exists" -ForegroundColor Green
        $SuccessCount++
    } else {
        Write-Host "❌ Chart.yaml missing" -ForegroundColor Red
        $ErrorCount++
    }

    # Check values.yaml
    if (Test-Path "$Chart\values.yaml") {
        Write-Host "✓ values.yaml exists" -ForegroundColor Green
        $SuccessCount++
    } else {
        Write-Host "❌ values.yaml missing" -ForegroundColor Red
        $ErrorCount++
    }

    # Check templates directory
    if (Test-Path "$Chart\templates" -PathType Container) {
        Write-Host "✓ templates/ directory exists" -ForegroundColor Green
        $SuccessCount++
    } else {
        Write-Host "❌ templates/ directory missing" -ForegroundColor Red
        $ErrorCount++
    }

    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Checking Prerequisites" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check kubectl
if (Get-Command kubectl -ErrorAction SilentlyContinue) {
    Write-Host "✓ kubectl is installed" -ForegroundColor Green
    kubectl version --client --short 2>$null
    if ($LASTEXITCODE -ne 0) {
        kubectl version --client 2>&1 | Select-Object -First 1
    }
} else {
    Write-Host "⚠ kubectl is not installed" -ForegroundColor Yellow
    Write-Host "Comes with Docker Desktop or install: choco install kubernetes-cli" -ForegroundColor Yellow
}

# Check minikube
if (Get-Command minikube -ErrorAction SilentlyContinue) {
    Write-Host "✓ minikube is installed" -ForegroundColor Green
    minikube version --short 2>$null
    if ($LASTEXITCODE -ne 0) {
        minikube version | Select-Object -First 1
    }
} else {
    Write-Host "⚠ minikube is not installed" -ForegroundColor Yellow
    Write-Host "Install: choco install minikube" -ForegroundColor Yellow
}

# Check docker
if (Get-Command docker -ErrorAction SilentlyContinue) {
    Write-Host "✓ docker is installed" -ForegroundColor Green
    docker --version
} else {
    Write-Host "❌ docker is not installed" -ForegroundColor Red
    Write-Host "Install Docker Desktop from docker.com" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Validation Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Successful checks: $SuccessCount" -ForegroundColor Green
Write-Host "Failed checks: $ErrorCount" -ForegroundColor $(if ($ErrorCount -eq 0) { "Green" } else { "Red" })
Write-Host ""

if ($ErrorCount -eq 0) {
    Write-Host "✅ All validations passed!" -ForegroundColor Green
    Write-Host "Charts are ready for deployment." -ForegroundColor Green
    exit 0
} else {
    Write-Host "❌ $ErrorCount validation(s) failed" -ForegroundColor Red
    Write-Host "Please fix the errors before deploying." -ForegroundColor Yellow
    exit 1
}
