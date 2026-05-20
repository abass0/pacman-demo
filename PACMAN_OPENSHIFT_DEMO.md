# Pacman OpenShift Demo - Complete Solution

## 1. Solution Architecture

### Overview
This demo showcases a complete CI/CD pipeline for a Node.js application (Pacman game) with automated environment promotion using OpenShift Pipelines (Tekton). The workflow demonstrates:

- **Source-to-Image (S2I) build strategy** using OpenShift's native Node.js builder
- **Multi-environment promotion** (dev → qa → prod) within a single cluster
- **Event-driven automation** with GitHub webhooks triggering Tekton pipelines
- **Image promotion strategy** using image tags and namespace-scoped ImageStreams
- **Visual change tracking** through automated deployments

### Architecture Components

```
┌─────────────────────────────────────────────────────────────────────┐
│                          GitHub Repository                          │
│                    (Source Code + Manifests)                        │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         │ Webhook (push event)
                         ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    OpenShift Cluster                                │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  pacman namespace (CI/CD Control Plane)                      │ │
│  │  - EventListener (webhook receiver)                          │ │
│  │  - Pipeline (build + deploy + promote)                       │ │
│  │  - BuildConfig (S2I Node.js build)                          │ │
│  │  - ImageStream (image registry)                             │ │
│  └──────────────────────────────────────────────────────────────┘ │
│                         │                                           │
│                         │ Image Promotion Flow                      │
│                         ▼                                           │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  dev namespace                                               │ │
│  │  - Deployment (auto-rollout on image update)                │ │
│  │  - Service + Route                                          │ │
│  │  - MongoDB (ephemeral)                                      │ │
│  └──────────────────────────────────────────────────────────────┘ │
│                         │                                           │
│                         │ Manual/Automated Promotion                │
│                         ▼                                           │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  qa namespace                                                │ │
│  │  - Deployment                                                │ │
│  │  - Service + Route                                          │ │
│  │  - MongoDB                                                   │ │
│  └──────────────────────────────────────────────────────────────┘ │
│                         │                                           │
│                         │ Manual Promotion (approval gate)          │
│                         ▼                                           │
│  ┌──────────────────────────────────────────────────────────────┐ │
│  │  prod namespace                                              │ │
│  │  - Deployment                                                │ │
│  │  - Service + Route                                          │ │
│  │  - MongoDB (persistent storage)                             │ │
│  └──────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────┘
```

### Technology Stack
- **Platform**: OpenShift 4.x
- **CI/CD**: OpenShift Pipelines (Tekton)
- **Build Strategy**: Source-to-Image (S2I) with Node.js 18 builder
- **Application**: Node.js 18 + Express + MongoDB
- **Container Runtime**: CRI-O
- **Image Registry**: OpenShift internal registry
- **Event Handling**: Tekton EventListener + TriggerBinding + TriggerTemplate

---

## 2. Final Git Repository Structure

```
pacman/
├── README.md
├── app.js                          # Express application entry
├── package.json
├── bin/
│   └── server.js                   # Server startup
├── lib/
│   ├── config.js
│   └── database.js
├── routes/
│   ├── highscores.js
│   ├── location.js
│   └── user.js
├── views/
│   ├── error.jade
│   ├── index.jade
│   └── layout.jade
├── public/
│   ├── index.html                  # Main game UI
│   ├── style.css
│   ├── pacman-canvas.css          # 🎨 DEMO CHANGE TARGET
│   ├── pacman-canvas.js
│   ├── img/
│   │   ├── *.svg
│   │   └── *.png
│   ├── js/
│   ├── fonts/
│   └── data/
│
└── openshift/                      # OpenShift manifests
    ├── namespaces/
    │   ├── 01-namespaces.yaml     # All 4 namespaces
    │   └── 02-rbac.yaml           # Cross-namespace RBAC
    │
    ├── pacman-namespace/           # CI/CD control plane
    │   ├── imagestream.yaml
    │   ├── buildconfig.yaml
    │   ├── serviceaccount.yaml
    │   ├── pipeline.yaml
    │   ├── tasks/
    │   │   ├── git-clone.yaml
    │   │   ├── buildah-build.yaml
    │   │   ├── deploy-to-environment.yaml
    │   │   └── tag-image.yaml
    │   └── triggers/
    │       ├── eventlistener.yaml
    │       ├── triggerbinding.yaml
    │       └── triggertemplate.yaml
    │
    ├── dev/
    │   ├── deployment.yaml
    │   ├── service.yaml
    │   ├── route.yaml
    │   └── mongodb.yaml
    │
    ├── qa/
    │   ├── deployment.yaml
    │   ├── service.yaml
    │   ├── route.yaml
    │   └── mongodb.yaml
    │
    └── prod/
        ├── deployment.yaml
        ├── service.yaml
        ├── route.yaml
        └── mongodb-persistent.yaml
```

**Why this structure?**
- **Separation of Concerns**: CI/CD resources in `pacman` namespace, application deployments in environment-specific namespaces
- **Manifest Organization**: Grouped by namespace for easy management
- **Reusability**: Tasks are modular and can be reused across pipelines
- **Version Control**: All infrastructure as code alongside application code

---

## 3. Environment Explanation

### Namespace Strategy

| Namespace | Purpose | Characteristics | Data Persistence |
|-----------|---------|----------------|------------------|
| **pacman** | CI/CD control plane | - Hosts all Tekton pipelines, tasks, triggers<br>- Contains BuildConfig and ImageStream<br>- EventListener receives webhooks<br>- Cross-namespace deployment permissions | N/A |
| **dev** | Development environment | - Auto-deploy on every commit<br>- Ephemeral MongoDB<br>- Latest image tag<br>- Rapid iteration | Ephemeral |
| **qa** | Quality assurance | - Manual/automated promotion from dev<br>- Stable image tags<br>- Testing and validation | Ephemeral |
| **prod** | Production | - Manual promotion only<br>- Persistent MongoDB storage<br>- Versioned image tags<br>- High availability ready | Persistent (PVC) |

### Why Separate Namespaces?
1. **Isolation**: Each environment has its own resources, quotas, and limits
2. **RBAC**: Fine-grained access control per environment
3. **Realistic simulation**: Mimics multi-cluster production scenarios
4. **Demo clarity**: Visually distinct in OpenShift Console

### Image Promotion Strategy

```
Build Phase (pacman namespace):
  git commit → webhook → pipeline → BuildConfig → ImageStream:latest

Promotion Flow:
  dev:    pacman/pacman:latest
  qa:     pacman/pacman:qa-v1.2.3
  prod:   pacman/pacman:prod-v1.2.3
```

- **dev** always uses `:latest` tag (continuous deployment)
- **qa** uses `:qa-<version>` tags (tested builds)
- **prod** uses `:prod-<version>` tags (approved releases)
- Tags are created by the pipeline using `oc tag` command

---

## 4. CI/CD Workflow Explanation

### Build and Deploy Pipeline Flow

```
┌─────────────┐
│ Git Push    │
└──────┬──────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ EventListener receives webhook          │
│ - Validates payload                     │
│ - Extracts commit SHA, branch, repo     │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ TriggerBinding extracts parameters      │
│ - git-url, git-revision, git-repo-name  │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ TriggerTemplate creates PipelineRun     │
│ - Instantiates pipeline with params     │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Pipeline Task 1: git-clone              │
│ - Clone source code to workspace        │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Pipeline Task 2: build-image            │
│ - Trigger BuildConfig                   │
│ - S2I builds container image            │
│ - Push to ImageStream:latest            │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Pipeline Task 3: deploy-to-dev          │
│ - Tag image as latest                   │
│ - Patch dev/deployment                  │
│ - Trigger rollout in dev namespace      │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Pipeline Task 4: verify-dev             │
│ - Wait for deployment ready             │
│ - Health check dev route                │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Pipeline Task 5: promote-to-qa          │
│ - Tag image as qa-<timestamp>           │
│ - Update qa/deployment image            │
│ - Trigger rollout in qa namespace       │
│ (Optional: can be manual approval)      │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│ Manual Gate: Promote to Production      │
│ - Separate pipeline or manual oc tag    │
└─────────────────────────────────────────┘
```

### Key Pipeline Features

1. **Workspace**: Shared volume across tasks for source code
2. **Image Stream Integration**: Native OpenShift image promotion
3. **Cross-Namespace Deployment**: Pipeline in `pacman` deploys to `dev`, `qa`, `prod`
4. **Rollout Verification**: Ensures deployment succeeds before promotion
5. **Parameterized**: Git URL, revision, and target environments configurable

---

## 5. Event Listener and Webhook Explanation

### How It Works

1. **GitHub Webhook Configuration**:
   - In GitHub repo settings, configure webhook
   - Payload URL: `https://<eventlistener-route>/`
   - Content type: `application/json`
   - Events: `push`
   - Secret: Optional (recommended for production)

2. **EventListener**:
   - Exposes HTTP endpoint via Route
   - Listens for incoming webhook POST requests
   - Validates GitHub payload structure
   - Passes data to TriggerBinding

3. **TriggerBinding**:
   - Extracts relevant fields from webhook JSON
   - Maps to pipeline parameters:
     - `$(body.repository.url)` → `git-url`
     - `$(body.head_commit.id)` → `git-revision`
     - `$(body.repository.name)` → `app-name`

4. **TriggerTemplate**:
   - Defines PipelineRun template
   - Substitutes parameters from TriggerBinding
   - Creates new PipelineRun instance

### Security Considerations
- EventListener runs as ServiceAccount with limited permissions
- RBAC restricts cross-namespace access to specific operations
- Webhook secret validation (optional, add via Interceptor)
- Route can be secured with OAuth proxy

---

## 6. YAML Manifests

All manifests have been created in the `/openshift` directory structure. Each manifest includes:
- Purpose and description
- Dependencies
- Why it's necessary
- Usage annotations

**Directory structure created:**
```
openshift/
├── namespaces/           # Namespace and RBAC setup
├── pacman-namespace/     # CI/CD control plane
│   ├── tasks/           # Reusable Tekton tasks
│   └── triggers/        # Webhook automation
├── dev/                 # Development environment
├── qa/                  # QA environment
└── prod/                # Production environment
```

Refer to individual manifest files for complete YAML definitions.

---

## 7. Required Code Changes for Visual Demo

To demonstrate the CI/CD pipeline working end-to-end, we need a simple visual change that's immediately noticeable when the application loads.

### Strategy: Change Theme Color

The Pacman application uses a distinctive red color scheme (`#c80a0a`, `#c00202`) throughout the UI. Changing this to another vibrant color will be immediately visible.

### File to Modify: `public/pacman-canvas.css`

**Current code (lines 24, 45, 189, 197):**
```css
/* Line 24 */
background: #c80a0a;

/* Line 45 */
background: #c80a0a;

/* Line 189 */
background: none repeat scroll 0% 0% #C80A0A;

/* Line 197 */
background: #c00202;
```

**Modified code (change to blue theme):**
```css
/* Line 24 */
background: #0a7ac8;  /* Blue instead of red */

/* Line 45 */
background: #0a7ac8;

/* Line 189 */
background: none repeat scroll 0% 0% #0a7ac8;

/* Line 197 */
background: #0270c0;
```

**Alternative: Green theme for QA/Prod differentiation:**
```css
background: #0ac85a;  /* Green */
```

**Alternative: Purple theme:**
```css
background: #8a0ac8;  /* Purple */
```

### Why This Change Works for Demo:

1. **Instantly visible**: Users see the color change immediately on page load
2. **Non-breaking**: Doesn't affect functionality
3. **Easy to revert**: Single file, simple CSS changes
4. **Clear cause-effect**: Git commit → Pipeline → Visual change
5. **Multiple variations**: Can use different colors for different demo iterations

### Demo Script for Code Change:

```bash
# Make the change locally
sed -i 's/#c80a0a/#0a7ac8/g' public/pacman-canvas.css
sed -i 's/#c00202/#0270c0/g' public/pacman-canvas.css

# Commit and push
git add public/pacman-canvas.css
git commit -m "Change theme from red to blue for demo"
git push origin main

# Webhook triggers → Pipeline runs → Dev auto-deploys → Blue theme visible
```

### Additional Visual Change Options:

**1. Change page title (simpler):**
- File: `public/index.html`
- Line 7: `<title>Pac-Man</title>`
- Change to: `<title>Pac-Man - OpenShift Demo</title>`

**2. Add environment banner (more complex):**
- Add environment indicator to UI showing "DEV", "QA", or "PROD"
- Requires JavaScript modification in `pacman-canvas.js`

**3. Change background pattern:**
- File: `public/style.css`
- Line 45: `background: url('img/bg-pattern-black.png') repeat;`
- Replace with solid color or different pattern

---

## 8. Complete oc Commands for Demo Execution

### Phase 1: Cluster Preparation

```bash
# Verify OpenShift Pipelines operator is installed
oc get pods -n openshift-pipelines

# If not installed:
# Install via OperatorHub in OpenShift Console
# Or via CLI (requires cluster-admin):
cat <<EOF | oc apply -f -
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: openshift-pipelines-operator
  namespace: openshift-operators
spec:
  channel: latest
  name: openshift-pipelines-operator-rh
  source: redhat-operators
  sourceNamespace: openshift-marketplace
EOF

# Wait for operator to be ready
oc get csv -n openshift-operators | grep pipelines
```

### Phase 2: Create Namespaces and RBAC

```bash
# Create all namespaces
oc apply -f openshift/namespaces/01-namespaces.yaml

# Verify namespaces
oc get namespaces | grep -E 'pacman|dev|qa|prod'

# Apply RBAC
oc apply -f openshift/namespaces/02-rbac.yaml

# Verify service accounts
oc get sa -n pacman
```

### Phase 3: Setup CI/CD Control Plane (pacman namespace)

```bash
# Create ImageStream
oc apply -f openshift/pacman-namespace/imagestream.yaml

# Create BuildConfig
oc apply -f openshift/pacman-namespace/buildconfig.yaml

# Create Tekton Tasks
oc apply -f openshift/pacman-namespace/tasks/

# Verify tasks
oc get tasks -n pacman

# Create Pipeline
oc apply -f openshift/pacman-namespace/pipeline.yaml

# Verify pipelines
oc get pipelines -n pacman

# Create Triggers
oc apply -f openshift/pacman-namespace/triggers/

# Verify EventListener
oc get eventlistener -n pacman
oc get route -n pacman

# Get webhook URL
WEBHOOK_URL=$(oc get route pacman-webhook -n pacman -o jsonpath='{.spec.host}')
echo "Webhook URL: https://${WEBHOOK_URL}"
```

### Phase 4: Deploy Application Environments

```bash
# Deploy to DEV
oc apply -f openshift/dev/

# Verify dev deployment
oc get all -n dev
oc get route -n dev

# Deploy to QA
oc apply -f openshift/qa/

# Verify qa deployment
oc get all -n qa

# Deploy to PROD
oc apply -f openshift/prod/

# Verify prod deployment
oc get all -n prod

# Get all application URLs
echo "=== Application URLs ==="
echo "DEV:  https://$(oc get route pacman -n dev -o jsonpath='{.spec.host}')"
echo "QA:   https://$(oc get route pacman -n qa -o jsonpath='{.spec.host}')"
echo "PROD: https://$(oc get route pacman -n prod -o jsonpath='{.spec.host}')"
```

### Phase 5: Initial Deployment to Pacman Namespace (Simple Demo)

For initial demo showing basic deployment before CI/CD:

```bash
# Simple deployment in pacman namespace
oc new-app https://github.com/abass0/pacman \
  --name=pacman \
  --strategy=source \
  --image-stream=nodejs:18-ubi8 \
  -n pacman

# Expose service
oc expose svc/pacman -n pacman

# Get URL
oc get route pacman -n pacman
```

### Phase 6: Trigger First Pipeline Run

```bash
# Manual pipeline run (before webhook setup)
oc create -f - <<EOF
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: pacman-build-deploy-manual-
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

# Watch pipeline execution
tkn pipelinerun logs -f -n pacman

# Or via OpenShift Console
# Navigate to: Pipelines → PipelineRuns → (select latest run)
```

### Phase 7: Configure GitHub Webhook

```bash
# Get webhook URL
WEBHOOK_URL=$(oc get route pacman-webhook -n pacman -o jsonpath='{.spec.host}')
echo "Configure this URL in GitHub:"
echo "https://${WEBHOOK_URL}"

# In GitHub repository:
# Settings → Webhooks → Add webhook
# Payload URL: https://<webhook-url>/
# Content type: application/json
# Events: Just the push event
# Active: ✓
```

### Phase 8: Promote to QA

```bash
# Manual QA promotion
oc create -f - <<EOF
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: pacman-promote-qa-
  namespace: pacman
spec:
  pipelineRef:
    name: pacman-promote-qa
  params:
  - name: app-name
    value: pacman
  - name: source-tag
    value: dev
  - name: qa-tag
    value: qa-v1.0.0
  serviceAccountName: pipeline
EOF

# Watch QA promotion
tkn pipelinerun logs -f -n pacman
```

### Phase 9: Promote to Production

```bash
# Production promotion (manual approval)
oc create -f - <<EOF
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: pacman-promote-prod-
  namespace: pacman
spec:
  pipelineRef:
    name: pacman-promote-prod
  params:
  - name: app-name
    value: pacman
  - name: source-tag
    value: qa-v1.0.0
  - name: prod-tag
    value: prod-v1.0.0
  serviceAccountName: pipeline
EOF

# Alternative: Simple tag promotion
oc tag pacman/pacman:qa-v1.0.0 pacman/pacman:prod-v1.0.0 -n pacman
oc set image deployment/pacman pacman=image-registry.openshift-image-registry.svc:5000/pacman/pacman:prod-v1.0.0 -n prod
```

### Phase 10: Monitoring and Troubleshooting

```bash
# View pipeline runs
oc get pipelineruns -n pacman

# View specific pipeline run
tkn pipelinerun describe <pipelinerun-name> -n pacman

# View logs
tkn pipelinerun logs <pipelinerun-name> -n pacman

# View builds
oc get builds -n pacman

# View build logs
oc logs -f build/pacman-1 -n pacman

# View deployment status
oc rollout status deployment/pacman -n dev
oc get pods -n dev

# View events
oc get events -n dev --sort-by='.lastTimestamp'

# Debug pod
oc describe pod <pod-name> -n dev
oc logs <pod-name> -n dev

# Check ImageStream tags
oc describe is/pacman -n pacman
```

---

## 9. Full Demonstration Flow

### Pre-Demo Checklist

- [ ] OpenShift cluster accessible
- [ ] OpenShift Pipelines operator installed
- [ ] GitHub repository forked (for webhook write access)
- [ ] `oc` CLI configured and logged in
- [ ] Browser windows open for:
  - OpenShift Console (Pipelines view)
  - GitHub repository
  - Application URLs (dev, qa, prod)

### Demo Script (15-20 minutes)

#### Part 1: Introduction (2 min)

**Narrative:**
> "Today I'll demonstrate a complete CI/CD pipeline on OpenShift, showcasing:
> - Multi-environment deployment strategy
> - Automated builds with Source-to-Image
> - GitOps-driven deployments via webhooks
> - Image promotion across dev, qa, and production
>
> We're using a classic Pacman game as our application - simple to understand, but the patterns apply to any containerized application."

**Actions:**
- Show architecture diagram
- Show GitHub repository structure

#### Part 2: Infrastructure Setup (3 min)

**Narrative:**
> "Our infrastructure uses namespace-based environment separation. We have four namespaces: 
> - **pacman** - CI/CD control plane with pipelines and image registry
> - **dev, qa, prod** - Application environments with independent configurations"

**Commands:**
```bash
# Show namespaces
oc get namespaces | grep -E 'pacman|dev|qa|prod'

# Show CI/CD resources
oc get pipelines,tasks,eventlistener -n pacman

# Show ImageStream
oc describe is/pacman -n pacman
```

**Show in Console:**
- Navigate to Pipelines → Pipelines
- Show `pacman-build-deploy` pipeline visualization

#### Part 3: Initial Simple Deployment (3 min)

**Narrative:**
> "First, let's deploy the application in the simplest way to the pacman namespace, just to show it working."

**Commands:**
```bash
# Simple deployment
oc new-app https://github.com/abass0/pacman --name=pacman -n pacman
oc expose svc/pacman -n pacman

# Wait and show
oc get route pacman -n pacman
```

**Actions:**
- Open route URL in browser
- Play Pacman briefly to show it works
- Note the red color scheme

#### Part 4: Environment Promotion Demonstration (4 min)

**Narrative:**
> "Now let's see the full CI/CD pipeline. We have three environments already deployed with different characteristics:
> - **Dev**: Single replica, ephemeral database, latest images
> - **QA**: Two replicas, stable versions
> - **Prod**: Three replicas, persistent storage, anti-affinity"

**Commands:**
```bash
# Show deployments
oc get deployments -n dev
oc get deployments -n qa
oc get deployments -n prod

# Show routes
echo "DEV:  $(oc get route pacman -n dev -o jsonpath='{.spec.host}')"
echo "QA:   $(oc get route pacman -n qa -o jsonpath='{.spec.host}')"
echo "PROD: $(oc get route pacman -n prod -o jsonpath='{.spec.host}')"
```

**Actions:**
- Open all three URLs in browser tabs
- Show they're initially identical (or show dev has latest if already deployed)

#### Part 5: Trigger Pipeline via Webhook (5 min)

**Narrative:**
> "Now the exciting part. I'll make a simple visual change to the code - changing the color scheme from red to blue. When I commit and push, GitHub will trigger our pipeline automatically."

**Commands:**
```bash
# Make code change
cd /path/to/pacman-repo
sed -i 's/#c80a0a/#0a7ac8/g' public/pacman-canvas.css
sed -i 's/#c00202/#0270c0/g' public/pacman-canvas.css

# Commit and push
git add public/pacman-canvas.css
git commit -m "Demo: Change theme from red to blue"
git push origin main
```

**Show in Console:**
- Navigate to Pipelines → PipelineRuns
- Watch new PipelineRun appear automatically
- Click on running PipelineRun
- Show logs of each task:
  1. fetch-repository (cloning code)
  2. build-image (S2I build)
  3. tag-for-dev
  4. deploy-to-dev

**Show in Browser:**
- Refresh dev environment URL
- **Show blue theme** instead of red
- QA and Prod still show red (unchanged)

#### Part 6: QA Promotion (2 min)

**Narrative:**
> "The dev environment now has our change. After testing, we promote to QA with a versioned tag."

**Commands:**
```bash
# Trigger QA promotion
oc create -f - <<EOF
apiVersion: tekton.dev/v1beta1
kind: PipelineRun
metadata:
  generateName: pacman-promote-qa-
  namespace: pacman
spec:
  pipelineRef:
    name: pacman-promote-qa
  params:
  - name: qa-tag
    value: qa-v1.1.0
  serviceAccountName: pipeline
EOF
```

**Show:**
- Pipeline runs
- QA deployment updates
- Refresh QA URL → now shows blue theme

#### Part 7: Production Promotion (1 min)

**Narrative:**
> "Finally, after QA approval, we promote to production. This is a manual gate - no automatic production deployments."

**Commands:**
```bash
# Promote to prod
oc tag pacman/pacman:qa-v1.1.0 pacman/pacman:prod-v1.1.0 -n pacman
oc set image deployment/pacman pacman=image-registry.openshift-image-registry.svc:5000/pacman/pacman:prod-v1.1.0 -n prod

# Watch rollout
oc rollout status deployment/pacman -n prod
```

**Show:**
- Production pods rolling update
- Refresh prod URL → blue theme
- All environments now synchronized

### Demo Conclusion

**Narrative:**
> "What we've demonstrated:
> - ✓ Automated CI/CD pipeline triggered by git commit
> - ✓ Source-to-Image builds (no Dockerfile management)
> - ✓ Image promotion strategy (single build, multiple deployments)
> - ✓ Environment-specific configurations
> - ✓ OpenShift-native tooling (Tekton, ImageStreams, Routes)
>
> This pattern scales to:
> - Multiple microservices
> - Multi-cluster deployments
> - Advanced deployment strategies (blue/green, canary)
> - Integration with external tools (SonarQube, Nexus, etc.)"

---

## 10. Future Improvements and Advanced Features

### 1. **Security Enhancements**

**Webhook Secret Validation:**
```yaml
# Add to TriggerTemplate
interceptors:
- name: github
  params:
  - name: secretRef
    value:
      secretName: github-webhook-secret
      secretKey: token
```

**Image Signing:**
- Integrate Sigstore/Cosign for image signing
- Add verification step in pipeline before deployment

**Vulnerability Scanning:**
```yaml
# Add task to pipeline
- name: scan-image
  taskRef:
    name: trivy-scanner
  runAfter:
  - build-image
```

### 2. **Advanced Deployment Strategies**

**Blue/Green Deployment:**
- Maintain two identical production environments
- Switch traffic via Route weight

**Canary Deployment:**
```yaml
# Canary service
spec:
  traffic:
  - revisionName: pacman-v1
    percent: 90
  - revisionName: pacman-v2
    percent: 10
```

**Progressive Delivery with Argo Rollouts:**
- Install Argo Rollouts operator
- Automated rollback on metrics degradation

### 3. **Observability**

**Metrics:**
- Integrate Prometheus ServiceMonitor
- Custom application metrics (game scores, player count)

**Distributed Tracing:**
- Add OpenTelemetry instrumentation
- Integrate with Jaeger/Tempo

**Logging:**
```yaml
# Centralized logging with Loki
- name: LOG_LEVEL
  value: info
- name: LOG_FORMAT
  value: json
```

### 4. **Testing Integration**

**Unit Tests in Pipeline:**
```yaml
- name: run-tests
  taskRef:
    name: npm-test
  runAfter:
  - fetch-repository
```

**Integration Tests:**
- Selenium tests after deployment
- API smoke tests

**Load Testing:**
- K6 or Locust integration
- Performance gates before production

### 5. **GitOps with Argo CD**

**Declarative Deployment:**
- Store manifests in Git
- Argo CD syncs automatically
- Provides UI for deployment status

**Application Set:**
```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: pacman-environments
spec:
  generators:
  - list:
      elements:
      - env: dev
      - env: qa
      - env: prod
```

### 6. **Database Management**

**MongoDB Replica Set:**
- Deploy MongoDB StatefulSet with 3 replicas
- Automated failover

**Database Migrations:**
- Add migration task to pipeline
- Version-controlled schema changes

**Backup Strategy:**
```bash
# Automated backups to S3
oc create cronjob mongodb-backup \
  --schedule="0 2 * * *" \
  --image=mongo:5.0 \
  -- mongodump --uri=mongodb://mongodb:27017/pacman
```

### 7. **Multi-Cluster Deployment**

**Cluster Architecture:**
- Dev cluster (lower cost)
- Prod cluster (high availability, multiple AZs)

**ACM (Advanced Cluster Management):**
- Central hub cluster
- Policy-based deployment
- Cluster fleet management

### 8. **Approval Gates**

**Manual Approval for Production:**
```yaml
# Using Tekton Custom Task
- name: wait-for-approval
  taskRef:
    apiVersion: custom.tekton.dev/v1alpha1
    kind: ApprovalTask
```

**Integration with ServiceNow/Jira:**
- Create change ticket
- Wait for approval
- Auto-deploy on approval

### 9. **Performance Optimizations**

**Pipeline Caching:**
- Cache npm dependencies between builds
- Shared workspace PVC

**Image Layer Caching:**
- Use BuildKit or Kaniko
- Faster subsequent builds

**Parallel Task Execution:**
```yaml
# Run lint and test in parallel
tasks:
- name: lint
  runAfter: [fetch-repository]
- name: test
  runAfter: [fetch-repository]
- name: build
  runAfter: [lint, test]
```

### 10. **Application Enhancements**

**Multi-Player Support:**
- WebSocket integration
- Redis for session state

**Leaderboard:**
- Global high scores
- Integration with external APIs

**Cloud Storage:**
- Store high scores in S3/Azure Blob
- Cross-cluster data sharing

**Feature Flags:**
- LaunchDarkly or Unleash integration
- A/B testing capabilities

### 11. **Cost Optimization**

**Autoscaling:**
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: pacman
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: pacman
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

**Resource Quotas:**
- Prevent environment sprawl
- Cost allocation by namespace

**Idle Resource Cleanup:**
- Auto-delete old PipelineRuns
- Clean up old image tags

### 12. **Disaster Recovery**

**Backup Strategy:**
- Velero for cluster backups
- MongoDB backups to object storage

**Disaster Recovery Testing:**
- Automated DR drills
- Recovery time objective (RTO) validation

**Multi-Region:**
- Active-passive configuration
- DNS failover with Route53/Traffic Manager

---

## Appendix A: Comparison of Deployment Approaches

### Option 1: S2I BuildConfig (Chosen)
**Pros:**
- Native OpenShift experience
- No Dockerfile needed
- Automatic base image updates
- Simple for demos

**Cons:**
- Less control over build process
- OpenShift-specific (not portable)

### Option 2: Buildah/Kaniko Task
**Pros:**
- Full control over build
- Portable across Kubernetes
- Layer caching

**Cons:**
- Requires Dockerfile
- More complex setup

### Option 3: External CI (GitHub Actions)
**Pros:**
- Familiar to developers
- Rich marketplace of actions

**Cons:**
- External dependency
- Less integrated with OpenShift

**Recommendation for Demo:** S2I BuildConfig - showcases OpenShift native capabilities.

---

## Appendix B: Resource Requirements

### Minimum Cluster Resources

| Component | CPU Request | Memory Request | Storage |
|-----------|-------------|----------------|---------|
| Pacman (dev) | 100m | 128Mi | - |
| MongoDB (dev) | 100m | 256Mi | Ephemeral |
| Pacman (qa) | 200m × 2 | 256Mi × 2 | - |
| MongoDB (qa) | 200m | 512Mi | Ephemeral |
| Pacman (prod) | 500m × 3 | 512Mi × 3 | - |
| MongoDB (prod) | 500m | 1Gi | 10Gi PVC |
| Pipeline Runs | 500m | 1Gi | 1Gi workspace |

**Total:** ~4 CPU cores, ~8Gi memory, ~15Gi storage

**Recommended Cluster:** OpenShift 4.12+ with at least 3 worker nodes (4 CPU, 16Gi memory each)

---

## Appendix C: Troubleshooting Guide

### Pipeline Fails at Build Step

**Symptom:** BuildConfig fails with npm errors

**Solution:**
```bash
# Check builder image
oc get istag nodejs:18-ubi8 -n openshift

# View build logs
oc logs -f build/pacman-1 -n pacman

# Common issues:
# - package.json missing or invalid
# - Network issues downloading dependencies
# - Insufficient resources
```

### Deployment Fails - ImagePullBackOff

**Symptom:** Pods stuck in ImagePullBackOff

**Solution:**
```bash
# Verify image exists
oc get istag -n pacman

# Check RBAC
oc policy who-can get imagestreams/layers -n pacman

# Verify image pull permissions
oc describe pod <pod-name> -n dev
```

### Webhook Not Triggering

**Symptom:** Git push doesn't trigger pipeline

**Solution:**
```bash
# Verify EventListener is running
oc get pods -n pacman | grep el-pacman

# Check route
oc get route pacman-webhook -n pacman

# Test webhook manually
curl -X POST https://<webhook-url>/ \
  -H "Content-Type: application/json" \
  -d '{"ref":"refs/heads/main","after":"test"}'

# Check GitHub webhook deliveries
# GitHub → Settings → Webhooks → Recent Deliveries
```

### Database Connection Failures

**Symptom:** Application logs show MongoDB connection errors

**Solution:**
```bash
# Verify MongoDB is running
oc get pods -n dev | grep mongodb

# Test connectivity from app pod
oc rsh deployment/pacman -n dev
nc -zv mongodb 27017

# Check environment variables
oc set env deployment/pacman --list -n dev
```

---

## Summary

This comprehensive solution provides:

✅ **Complete Infrastructure as Code** - All manifests for reproducible deployments
✅ **Automated CI/CD** - Webhook-driven pipeline with zero manual intervention
✅ **Multi-Environment Strategy** - Progressive promotion through dev, qa, prod
✅ **Native OpenShift Integration** - Leverages ImageStreams, Routes, S2I
✅ **Production-Ready Patterns** - RBAC, persistence, health checks, anti-affinity
✅ **Demo-Optimized** - Visual changes, clear narrative, impressive automation
✅ **Extensible Architecture** - Foundation for advanced features

**Total Time Investment:**
- Setup: 15 minutes
- Demo execution: 15-20 minutes
- Teardown: 2 minutes

**Demo Impact:**
- Shows OpenShift differentiation (S2I, ImageStreams, integrated pipelines)
- Demonstrates enterprise patterns (RBAC, multi-env, promotion)
- Provides talking points for upsell (ACM, ACS, Serverless, Service Mesh)

This solution is ready for immediate use in pre-sales demonstrations.

