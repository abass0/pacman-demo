# Pacman OpenShift Demo - Complete File Index

## 📚 Documentation Files

### Main Documentation
- **[README.md](./README.md)** - Quick start guide and overview
- **[PACMAN_OPENSHIFT_DEMO.md](./PACMAN_OPENSHIFT_DEMO.md)** - Complete technical documentation (comprehensive guide)
- **[QUICK_REFERENCE.md](./QUICK_REFERENCE.md)** - One-page demo cheat sheet
- **[ARCHITECTURE.md](./ARCHITECTURE.md)** - Architecture diagrams and flows
- **[INDEX.md](./INDEX.md)** - This file

### What to Read First
1. **README.md** - Get started quickly
2. **QUICK_REFERENCE.md** - Print for live demos
3. **PACMAN_OPENSHIFT_DEMO.md** - Deep dive into everything
4. **ARCHITECTURE.md** - Visual understanding of components

---

## 🔧 Automation Scripts

### Deployment Scripts
- **[deploy-demo.sh](./deploy-demo.sh)** - Automated deployment of entire demo
- **[cleanup-demo.sh](./cleanup-demo.sh)** - Remove all demo resources

### Usage
```bash
# Deploy everything
./deploy-demo.sh

# Clean up
./cleanup-demo.sh
```

---

## 📦 OpenShift Manifests

### Namespace Configuration
**Directory: `openshift/namespaces/`**

| File | Purpose | Resources Created |
|------|---------|-------------------|
| `01-namespaces.yaml` | Create all namespaces | 4 namespaces (pacman, dev, qa, prod) |
| `02-rbac.yaml` | RBAC configuration | 2 ServiceAccounts, 7 RoleBindings |

**Apply Order:** 1 → 2

---

### CI/CD Control Plane (pacman namespace)
**Directory: `openshift/pacman-namespace/`**

#### Core Resources

| File | Purpose | Type |
|------|---------|------|
| `imagestream.yaml` | Container image registry | ImageStream |
| `buildconfig.yaml` | S2I build configuration | BuildConfig |
| `pipeline.yaml` | Main CI/CD pipelines | 3 Pipelines |

#### Tekton Tasks
**Directory: `openshift/pacman-namespace/tasks/`**

| File | Purpose | Used By |
|------|---------|---------|
| `git-clone.yaml` | Clone source repository | All pipelines |
| `build-s2i.yaml` | Trigger BuildConfig | pacman-build-deploy |
| `deploy-to-environment.yaml` | Deploy to target namespace | All pipelines |
| `tag-image.yaml` | Tag images for promotion | Promotion pipelines |

#### Webhook Triggers
**Directory: `openshift/pacman-namespace/triggers/`**

| File | Purpose | Type |
|------|---------|------|
| `triggerbinding.yaml` | Extract webhook parameters | TriggerBinding |
| `triggertemplate.yaml` | Create PipelineRun template | TriggerTemplate |
| `eventlistener.yaml` | Webhook HTTP endpoint + Route | EventListener + Route |

**Application Order:**
1. Tasks
2. Pipeline
3. Triggers

---

### DEV Environment
**Directory: `openshift/dev/`**

| File | Purpose | Type | Characteristics |
|------|---------|------|----------------|
| `deployment.yaml` | Application deployment | Deployment | 1 replica, auto-deploy |
| `service.yaml` | Network service | Service | ClusterIP |
| `route.yaml` | External access | Route | HTTPS edge |
| `mongodb.yaml` | Database | Deployment + Service | Ephemeral storage |

**Purpose:** Continuous deployment environment, latest code

---

### QA Environment
**Directory: `openshift/qa/`**

| File | Purpose | Type | Characteristics |
|------|---------|------|----------------|
| `deployment.yaml` | Application deployment | Deployment | 2 replicas, manual promotion |
| `service.yaml` | Network service | Service | ClusterIP |
| `route.yaml` | External access | Route | HTTPS edge |
| `mongodb.yaml` | Database | Deployment + Service | Ephemeral storage |

**Purpose:** Testing environment, versioned releases

---

### PROD Environment
**Directory: `openshift/prod/`**

| File | Purpose | Type | Characteristics |
|------|---------|------|----------------|
| `deployment.yaml` | Application deployment | Deployment | 3 replicas, anti-affinity |
| `service.yaml` | Network service | Service | ClusterIP + session affinity |
| `route.yaml` | External access | Route | HTTPS edge |
| `mongodb-persistent.yaml` | Database + storage | Deployment + Service + PVC | Persistent 10Gi |

**Purpose:** Production environment, approved releases only

---

## 📊 File Statistics

```
Total Files Created: 30

Documentation:        5 files
Scripts:             2 files
YAML Manifests:     23 files
  ├─ Namespaces:      2 files
  ├─ CI/CD:          10 files
  ├─ DEV:             4 files
  ├─ QA:              4 files
  └─ PROD:            4 files
```

---

## 🗂️ Complete Directory Tree

```
demo-directory/
├── README.md                                    # Quick start
├── PACMAN_OPENSHIFT_DEMO.md                    # Complete documentation
├── QUICK_REFERENCE.md                          # Demo cheat sheet
├── ARCHITECTURE.md                             # Architecture diagrams
├── INDEX.md                                    # This file
├── deploy-demo.sh                              # Deployment automation
├── cleanup-demo.sh                             # Cleanup automation
│
└── openshift/                                  # All Kubernetes manifests
    │
    ├── namespaces/
    │   ├── 01-namespaces.yaml                 # Create 4 namespaces
    │   └── 02-rbac.yaml                       # ServiceAccounts + RBAC
    │
    ├── pacman-namespace/                       # CI/CD control plane
    │   ├── imagestream.yaml                   # Image registry
    │   ├── buildconfig.yaml                   # S2I build
    │   ├── pipeline.yaml                      # 3 pipelines
    │   │
    │   ├── tasks/                             # Reusable Tekton tasks
    │   │   ├── git-clone.yaml
    │   │   ├── build-s2i.yaml
    │   │   ├── deploy-to-environment.yaml
    │   │   └── tag-image.yaml
    │   │
    │   └── triggers/                          # Webhook automation
    │       ├── triggerbinding.yaml
    │       ├── triggertemplate.yaml
    │       └── eventlistener.yaml            # + Route
    │
    ├── dev/                                    # Development environment
    │   ├── deployment.yaml
    │   ├── service.yaml
    │   ├── route.yaml
    │   └── mongodb.yaml
    │
    ├── qa/                                     # QA environment
    │   ├── deployment.yaml
    │   ├── service.yaml
    │   ├── route.yaml
    │   └── mongodb.yaml
    │
    └── prod/                                   # Production environment
        ├── deployment.yaml
        ├── service.yaml
        ├── route.yaml
        └── mongodb-persistent.yaml
```

---

## 🚀 Deployment Order

### Phase 1: Foundation
```bash
oc apply -f openshift/namespaces/01-namespaces.yaml
oc apply -f openshift/namespaces/02-rbac.yaml
```

### Phase 2: CI/CD Infrastructure
```bash
oc apply -f openshift/pacman-namespace/imagestream.yaml
oc apply -f openshift/pacman-namespace/buildconfig.yaml
oc apply -f openshift/pacman-namespace/tasks/
oc apply -f openshift/pacman-namespace/pipeline.yaml
oc apply -f openshift/pacman-namespace/triggers/
```

### Phase 3: Application Environments
```bash
oc apply -f openshift/dev/
oc apply -f openshift/qa/
oc apply -f openshift/prod/
```

**Or use:** `./deploy-demo.sh` for automated deployment

---

## 🎯 Key Resources by Function

### Build & Image Management
- `pacman-namespace/buildconfig.yaml` - S2I build process
- `pacman-namespace/imagestream.yaml` - Image storage & tagging
- `pacman-namespace/tasks/build-s2i.yaml` - Build task

### Deployment Automation
- `pacman-namespace/pipeline.yaml` - 3 pipelines (build, qa-promote, prod-promote)
- `pacman-namespace/tasks/deploy-to-environment.yaml` - Deployment task
- `pacman-namespace/tasks/tag-image.yaml` - Image tagging

### Webhook Integration
- `pacman-namespace/triggers/eventlistener.yaml` - HTTP endpoint
- `pacman-namespace/triggers/triggerbinding.yaml` - Parameter extraction
- `pacman-namespace/triggers/triggertemplate.yaml` - PipelineRun creation

### Application Runtime
- `dev/deployment.yaml`, `qa/deployment.yaml`, `prod/deployment.yaml` - App pods
- `dev/service.yaml`, `qa/service.yaml`, `prod/service.yaml` - Networking
- `dev/route.yaml`, `qa/route.yaml`, `prod/route.yaml` - External access

### Data Persistence
- `dev/mongodb.yaml` - Ephemeral database
- `qa/mongodb.yaml` - Ephemeral database
- `prod/mongodb-persistent.yaml` - Persistent database (PVC)

---

## 📖 Documentation Cross-Reference

### For Quick Demo Execution
→ **QUICK_REFERENCE.md** - One-page cheat sheet

### For Understanding Architecture
→ **ARCHITECTURE.md** - Diagrams and flows

### For Complete Implementation Details
→ **PACMAN_OPENSHIFT_DEMO.md** - Full technical guide

### For Getting Started
→ **README.md** - Quick start guide

### For Code Modification Examples
→ **PACMAN_OPENSHIFT_DEMO.md** - Section 7: Required Code Changes

### For Troubleshooting
→ **PACMAN_OPENSHIFT_DEMO.md** - Appendix C: Troubleshooting Guide
→ **QUICK_REFERENCE.md** - Quick Troubleshooting section

---

## 🔍 Finding Specific Information

| What You Need | Where to Find It |
|---------------|------------------|
| **Quick start commands** | README.md |
| **Demo script** | QUICK_REFERENCE.md |
| **Architecture overview** | ARCHITECTURE.md |
| **YAML manifest explanations** | PACMAN_OPENSHIFT_DEMO.md |
| **Pipeline flow** | ARCHITECTURE.md → Pipeline Execution Flow |
| **RBAC setup** | openshift/namespaces/02-rbac.yaml |
| **Webhook configuration** | README.md → GitHub Webhook Configuration |
| **Environment differences** | QUICK_REFERENCE.md → Environment Comparison |
| **Visual code changes** | PACMAN_OPENSHIFT_DEMO.md → Section 7 |
| **Troubleshooting** | QUICK_REFERENCE.md, README.md |
| **Advanced features** | PACMAN_OPENSHIFT_DEMO.md → Section 10 |

---

## ✅ Pre-Demo Checklist

Using this index as a guide:

- [ ] Read **README.md** for overview
- [ ] Print **QUICK_REFERENCE.md** for live demo
- [ ] Review **ARCHITECTURE.md** for understanding
- [ ] Run `./deploy-demo.sh`
- [ ] Configure GitHub webhook (see README.md)
- [ ] Test webhook by making a commit
- [ ] Verify all environments accessible
- [ ] Practice demo flow from QUICK_REFERENCE.md

---

## 📞 Support Resources

- **OpenShift Documentation**: https://docs.openshift.com
- **Tekton Documentation**: https://tekton.dev/docs/
- **Source Repository**: https://github.com/abass0/pacman

---

**Last Updated:** 2026-05-20
**Version:** 1.0
**Status:** Production-ready for demos
