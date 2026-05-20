#!/bin/bash
###############################################################################
# Pacman OpenShift Demo - Cleanup Script
# Purpose: Remove all demo resources from OpenShift cluster
# Usage: ./cleanup-demo.sh
###############################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

###############################################################################
# Confirmation
###############################################################################

echo ""
log_warning "=============================================="
log_warning "  Pacman Demo Cleanup"
log_warning "=============================================="
echo ""
log_warning "This will DELETE the following namespaces and all their resources:"
echo "  - pacman (CI/CD control plane)"
echo "  - dev"
echo "  - qa"
echo "  - prod"
echo ""
log_warning "This action CANNOT be undone!"
echo ""

read -p "$(echo -e ${RED}Are you sure you want to continue? [y/N]:${NC} )" -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_info "Cleanup cancelled."
    exit 0
fi

###############################################################################
# Cleanup
###############################################################################

log_info "Starting cleanup..."
echo ""

# Delete namespaces (this cascades to all resources)
NAMESPACES=("pacman" "dev" "qa" "prod")

for ns in "${NAMESPACES[@]}"; do
    if oc get namespace $ns &> /dev/null; then
        log_info "Deleting namespace: $ns"
        oc delete namespace $ns --wait=false
    else
        log_info "Namespace $ns does not exist (already deleted)"
    fi
done

echo ""
log_info "Cleanup initiated. Namespaces are being deleted in the background."
log_info "This may take a few minutes to complete."
echo ""
log_info "Monitor deletion status with:"
echo "  oc get namespaces | grep -E 'pacman|dev|qa|prod'"
echo ""
log_info "Cleanup complete! ✓"
