#!/bin/bash
###############################################################################
# Pacman OpenShift Demo - Quick Deployment Script
# Purpose: Automated deployment of complete demo environment
# Usage: ./deploy-demo.sh
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

wait_for_deployment() {
    local namespace=$1
    local deployment=$2
    log_info "Waiting for deployment $deployment in namespace $namespace to be ready..."
    oc rollout status deployment/$deployment -n $namespace --timeout=5m
}

###############################################################################
# Pre-flight checks
###############################################################################

log_info "Starting Pacman OpenShift Demo deployment..."
echo ""

# Check oc is installed
if ! command -v oc &> /dev/null; then
    log_error "oc CLI not found. Please install OpenShift CLI."
    exit 1
fi

# Check if logged in
if ! oc whoami &> /dev/null; then
    log_error "Not logged into OpenShift. Please run 'oc login' first."
    exit 1
fi

log_success "Pre-flight checks passed"
echo ""

###############################################################################
# Phase 1: Create namespaces and RBAC
###############################################################################

log_info "Phase 1: Creating namespaces and RBAC..."

oc apply -f openshift/namespaces/01-namespaces.yaml
oc apply -f openshift/namespaces/02-rbac.yaml

log_success "Namespaces created: pacman, dev, qa, prod"
echo ""

###############################################################################
# Phase 2: Setup CI/CD Control Plane
###############################################################################

log_info "Phase 2: Setting up CI/CD control plane in pacman namespace..."

# ImageStream and BuildConfig
oc apply -f openshift/pacman-namespace/imagestream.yaml
oc apply -f openshift/pacman-namespace/buildconfig.yaml

# Tekton Tasks
oc apply -f openshift/pacman-namespace/tasks/

# Pipeline
oc apply -f openshift/pacman-namespace/pipeline.yaml

# Triggers
oc apply -f openshift/pacman-namespace/triggers/

log_success "CI/CD control plane configured"

# Wait for EventListener to be ready
sleep 5
oc wait --for=condition=Ready pod -l eventlistener=pacman-webhook-listener -n pacman --timeout=2m || true

# Get webhook URL
WEBHOOK_URL=$(oc get route pacman-webhook -n pacman -o jsonpath='{.spec.host}' 2>/dev/null || echo "pending")

if [ "$WEBHOOK_URL" != "pending" ]; then
    log_success "Webhook URL: https://${WEBHOOK_URL}"
else
    log_warning "Webhook route not ready yet. Check with: oc get route pacman-webhook -n pacman"
fi
echo ""

###############################################################################
# Phase 3: Deploy to DEV environment
###############################################################################

log_info "Phase 3: Deploying to DEV environment..."

oc apply -f openshift/dev/

log_info "Waiting for MongoDB in dev..."
wait_for_deployment dev mongodb

log_warning "Note: Pacman deployment in dev will fail initially (no image yet)"
log_info "First pipeline run will build the image and deploy automatically"
echo ""

###############################################################################
# Phase 4: Deploy to QA environment
###############################################################################

log_info "Phase 4: Deploying to QA environment..."

oc apply -f openshift/qa/

log_info "Waiting for MongoDB in qa..."
wait_for_deployment qa mongodb

log_warning "QA deployment will be updated after first promotion"
echo ""

###############################################################################
# Phase 5: Deploy to PROD environment
###############################################################################

log_info "Phase 5: Deploying to PROD environment..."

oc apply -f openshift/prod/

log_info "Waiting for MongoDB in prod..."
wait_for_deployment prod mongodb

log_warning "Production deployment will be updated after manual promotion"
echo ""

###############################################################################
# Phase 6: Initial build (optional)
###############################################################################

read -p "$(echo -e ${YELLOW}Do you want to trigger the first build now? [y/N]:${NC} )" -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    log_info "Triggering initial build..."

    cat <<EOF | oc create -f -
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: pacman-build-deploy-initial-
  namespace: pacman
spec:
  pipelineRef:
    name: pacman-build-deploy
  params:
  - name: git-url
    value: https://github.com/abass0/pacman
  - name: git-revision
    value: main
  - name: app-name
    value: pacman
  - name: image-namespace
    value: pacman
  workspaces:
  - name: shared-workspace
    volumeClaimTemplate:
      spec:
        accessModes:
        - ReadWriteOnce
        resources:
          requests:
            storage: 1Gi
  serviceAccountName: pipeline
  timeout: 1h0m0s
EOF

    log_info "Pipeline started. Monitor with:"
    echo "  tkn pipelinerun logs -f -n pacman"
    echo "  or via OpenShift Console: Pipelines → PipelineRuns"
else
    log_info "Skipping initial build. You can trigger it later with webhook or manual PipelineRun."
fi

echo ""

###############################################################################
# Summary
###############################################################################

log_success "=============================================="
log_success "  Pacman Demo Deployment Complete!"
log_success "=============================================="
echo ""

log_info "Next Steps:"
echo "  1. Configure GitHub webhook (if not already done):"
echo "     URL: https://${WEBHOOK_URL}"
echo "     Content-Type: application/json"
echo "     Events: push"
echo ""
echo "  2. Get application URLs:"
echo "     DEV:  https://$(oc get route pacman -n dev -o jsonpath='{.spec.host}' 2>/dev/null || echo 'pending')"
echo "     QA:   https://$(oc get route pacman -n qa -o jsonpath='{.spec.host}' 2>/dev/null || echo 'pending')"
echo "     PROD: https://$(oc get route pacman -n prod -o jsonpath='{.spec.host}' 2>/dev/null || echo 'pending')"
echo ""
echo "  3. Make a code change and push to trigger pipeline:"
echo "     sed -i 's/#c80a0a/#0a7ac8/g' public/pacman-canvas.css"
echo "     git commit -am 'Demo: Change theme color'"
echo "     git push origin main"
echo ""
echo "  4. Monitor pipeline:"
echo "     tkn pipelinerun list -n pacman"
echo "     tkn pipelinerun logs -f -n pacman"
echo ""
echo "  5. Promote to QA:"
echo "     oc create -f - <<EOF"
echo "     apiVersion: tekton.dev/v1beta1"
echo "     kind: PipelineRun"
echo "     metadata:"
echo "       generateName: pacman-promote-qa-"
echo "       namespace: pacman"
echo "     spec:"
echo "       pipelineRef:"
echo "         name: pacman-promote-qa"
echo "       params:"
echo "       - name: qa-tag"
echo "         value: qa-v1.0.0"
echo "       serviceAccountName: pipeline"
echo "     EOF"
echo ""

log_info "For troubleshooting, refer to PACMAN_OPENSHIFT_DEMO.md"
log_info "Enjoy your demo! 🎮"
