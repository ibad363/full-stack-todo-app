#!/bin/bash

# Helm Charts Validation Script
# This script validates all Helm charts before deployment

echo "========================================"
echo "Helm Charts Validation"
echo "========================================"
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if helm is installed
if ! command -v helm &> /dev/null; then
    echo -e "${RED}❌ Helm is not installed${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Helm is installed${NC}"
helm version --short
echo ""

# Chart directories
CHARTS=("helm/aura-task-db" "helm/aura-task-backend" "helm/aura-task-frontend")
PASSED=0
FAILED=0

echo "========================================"
echo "Linting Helm Charts"
echo "========================================"
echo ""

# Lint each chart
for CHART in "${CHARTS[@]}"; do
    echo "Linting $CHART..."
    if helm lint "$CHART" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ $CHART passed linting${NC}"
        ((PASSED++))
    else
        echo -e "${RED}❌ $CHART failed linting${NC}"
        helm lint "$CHART"
        ((FAILED++))
    fi
    echo ""
done

echo "========================================"
echo "Validating Chart Templates"
echo "========================================"
echo ""

# Validate templates can be rendered
for CHART in "${CHARTS[@]}"; do
    echo "Validating templates for $CHART..."
    if helm template test "$CHART" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ $CHART templates are valid${NC}"
    else
        echo -e "${RED}❌ $CHART templates are invalid${NC}"
        helm template test "$CHART"
        ((FAILED++))
    fi
    echo ""
done

echo "========================================"
echo "Checking Chart Structure"
echo "========================================"
echo ""

# Check required files exist
for CHART in "${CHARTS[@]}"; do
    echo "Checking structure of $CHART..."

    # Required files
    if [ -f "$CHART/Chart.yaml" ]; then
        echo -e "${GREEN}✓ Chart.yaml exists${NC}"
    else
        echo -e "${RED}❌ Chart.yaml missing${NC}"
        ((FAILED++))
    fi

    if [ -f "$CHART/values.yaml" ]; then
        echo -e "${GREEN}✓ values.yaml exists${NC}"
    else
        echo -e "${RED}❌ values.yaml missing${NC}"
        ((FAILED++))
    fi

    if [ -d "$CHART/templates" ]; then
        echo -e "${GREEN}✓ templates/ directory exists${NC}"
    else
        echo -e "${RED}❌ templates/ directory missing${NC}"
        ((FAILED++))
    fi

    echo ""
done

echo "========================================"
echo "Checking Prerequisites"
echo "========================================"
echo ""

# Check kubectl
if command -v kubectl &> /dev/null; then
    echo -e "${GREEN}✓ kubectl is installed${NC}"
    kubectl version --client --short 2>/dev/null || kubectl version --client 2>&1 | head -n 1
else
    echo -e "${YELLOW}⚠ kubectl is not installed${NC}"
fi

# Check minikube
if command -v minikube &> /dev/null; then
    echo -e "${GREEN}✓ minikube is installed${NC}"
    minikube version --short 2>/dev/null || minikube version | head -n 1
else
    echo -e "${YELLOW}⚠ minikube is not installed${NC}"
fi

# Check docker
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓ docker is installed${NC}"
    docker --version
else
    echo -e "${RED}❌ docker is not installed${NC}"
fi

echo ""
echo "========================================"
echo "Validation Summary"
echo "========================================"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ All validations passed!${NC}"
    echo "Charts are ready for deployment."
    exit 0
else
    echo -e "${RED}❌ $FAILED validation(s) failed${NC}"
    echo "Please fix the errors before deploying."
    exit 1
fi
