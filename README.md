# Pacman OpenShift CI/CD Demo

Complete demonstration environment for showcasing OpenShift Pipelines, multi-environment promotion, and GitOps workflows.

## 🎯 Demo Highlights

- **Automated CI/CD**: GitHub webhooks trigger Tekton pipelines automatically
- **Multi-Environment Promotion**: Dev → QA → Production workflow
- **Native OpenShift Integration**: S2I builds, ImageStreams, Routes
- **Visual Change Tracking**: Color theme changes visible across environments
- **Production-Ready Patterns**: RBAC, persistent storage, health checks

## 🚀 Quick Start

### Prerequisites

- OpenShift cluster (4.12+)
- OpenShift Pipelines operator installed
- `oc` CLI configured and logged in
- GitHub account (for webhook integration)

### Deploy Everything

```bash
./deploy-demo.sh
```

This script will:
1. ✅ Create namespaces (pacman, dev, qa, prod)
2. ✅ Configure RBAC and service accounts
3. ✅ Deploy CI/CD pipeline infrastructure
4. ✅ Deploy application to all environments
5. ✅ Set up webhook listener

### Clean Up

```bash
./cleanup-demo.sh
```

Removes all namespaces and resources.

## 📋 Demo Flow

### 1. Show Infrastructure

```bash
# Show namespaces
oc get namespaces | grep -E 'pacman|dev|qa|prod'

# Show pipeline components
oc get pipelines,tasks,eventlistener -n pacman

# Show deployments
oc get deployments --all-namespaces | grep pacman
```

### 2. Get Application URLs

```bash
echo "DEV:  https://$(oc get route pacman -n dev -o jsonpath='{.spec.host}')"
echo "QA:   https://$(oc get route pacman -n qa -o jsonpath='{.spec.host}')"
echo "PROD: https://$(oc get route pacman -n prod -o jsonpath='{.spec.host}')"
```

Open all three URLs in browser tabs.

### 3. Make Visual Change

In your local pacman repository:

```bash
# Change theme from red to blue
sed -i 's/#c80a0a/#0a7ac8/g' public/pacman-canvas.css
sed -i 's/#c00202/#0270c0/g' public/pacman-canvas.css

# Commit and push
git add public/pacman-canvas.css
git commit -m "Demo: Change theme to blue"
git push origin main
```

### 4. Watch Pipeline Execute

```bash
# Via CLI
tkn pipelinerun logs -f -n pacman

# Or via OpenShift Console
# Navigate to: Pipelines → PipelineRuns
```

### 5. Verify Dev Deployment

Refresh dev environment URL - theme is now blue!

### 6. Promote to QA

```bash
cat <<EOF | oc create -f -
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
    value: qa-v1.0.0
  serviceAccountName: pipeline
EOF
```

Refresh QA URL - now also blue.

### 7. Promote to Production

```bash
# Tag image
oc tag pacman/pacman:qa-v1.0.0 pacman/pacman:prod-v1.0.0 -n pacman

# Update deployment
oc set image deployment/pacman \
  pacman=image-registry.openshift-image-registry.svc:5000/pacman/pacman:prod-v1.0.0 \
  -n prod

# Watch rollout
oc rollout status deployment/pacman -n prod
```

Refresh production URL - synchronized!

## 📁 Repository Structure

```
.
├── README.md                          # This file
├── PACMAN_OPENSHIFT_DEMO.md          # Complete technical documentation
├── deploy-demo.sh                     # Automated deployment script
├── cleanup-demo.sh                    # Cleanup script
└── openshift/                         # All Kubernetes/OpenShift manifests
    ├── namespaces/                    # Namespace and RBAC definitions
    ├── pacman-namespace/              # CI/CD control plane
    │   ├── imagestream.yaml
    │   ├── buildconfig.yaml
    │   ├── pipeline.yaml
    │   ├── tasks/                     # Reusable Tekton tasks
    │   └── triggers/                  # EventListener, TriggerBinding, TriggerTemplate
    ├── dev/                           # Development environment
    ├── qa/                            # QA environment
    └── prod/                          # Production environment
```

## 🔧 GitHub Webhook Configuration

After deployment, configure webhook in your GitHub repository:

1. Go to: **Settings** → **Webhooks** → **Add webhook**
2. **Payload URL**: `https://<webhook-url>/` (from deploy script output)
3. **Content type**: `application/json`
4. **Events**: Select "Just the push event"
5. **Active**: ✓
6. **Save**

Get webhook URL:
```bash
oc get route pacman-webhook -n pacman -o jsonpath='{.spec.host}'
```

## 📊 Monitoring

### View Pipeline Runs

```bash
# List all pipeline runs
tkn pipelinerun list -n pacman

# View specific pipeline run
tkn pipelinerun describe <pipelinerun-name> -n pacman

# Follow logs
tkn pipelinerun logs -f <pipelinerun-name> -n pacman
```

### View Application Logs

```bash
# Dev environment
oc logs -f deployment/pacman -n dev

# QA environment
oc logs -f deployment/pacman -n qa

# Production
oc logs -f deployment/pacman -n prod
```

### View Events

```bash
oc get events -n dev --sort-by='.lastTimestamp'
```

## 🎨 Visual Change Examples

### Blue Theme (Default Demo)
```css
#c80a0a → #0a7ac8
#c00202 → #0270c0
```

### Green Theme
```css
#c80a0a → #0ac85a
#c00202 → #02c050
```

### Purple Theme
```css
#c80a0a → #8a0ac8
#c00202 → #7002c0
```

### Orange Theme
```css
#c80a0a → #ff8c00
#c00202 → #ff6602
```

## 🐛 Troubleshooting

### Pipeline Stuck in Pending

```bash
# Check PVC creation
oc get pvc -n pacman

# Check service account permissions
oc describe sa pipeline -n pacman
```

### ImagePullBackOff in Dev/QA/Prod

```bash
# Verify image exists
oc get istag -n pacman

# Check RBAC for image pulling
oc describe rolebinding image-puller-dev -n pacman
```

### MongoDB Connection Failed

```bash
# Check MongoDB pod status
oc get pods -n dev | grep mongodb

# Test connectivity
oc rsh deployment/pacman -n dev
nc -zv mongodb 27017
```

### Webhook Not Triggering

```bash
# Check EventListener pod
oc get pods -n pacman | grep el-pacman

# View EventListener logs
oc logs -l eventlistener=pacman-webhook-listener -n pacman

# Test webhook manually
curl -X POST https://<webhook-url>/ \
  -H "Content-Type: application/json" \
  -d '{"ref":"refs/heads/main","after":"test123"}'
```

## 📚 Documentation

- **[PACMAN_OPENSHIFT_DEMO.md](./PACMAN_OPENSHIFT_DEMO.md)**: Complete technical documentation
  - Detailed architecture
  - All YAML manifests explained
  - Advanced features and improvements
  - Comparison of deployment approaches

## 🎯 Demo Talking Points

### For Developers
- "No Dockerfile needed - OpenShift's S2I handles the build"
- "One git commit triggers the entire pipeline automatically"
- "Image promotion means build once, deploy many times"

### For Operations
- "RBAC controls which teams can deploy to which environments"
- "Persistent storage for production, ephemeral for dev/qa"
- "Pod anti-affinity ensures high availability"

### For Management
- "Reduces time-to-market with automated pipelines"
- "Consistent deployments across all environments"
- "Audit trail through git commits and pipeline runs"

### OpenShift Differentiators
- **S2I Builds**: No Dockerfile management, automatic security updates
- **ImageStreams**: Built-in image registry with tag management
- **Integrated Pipelines**: Tekton as a native Kubernetes solution
- **Routes**: Automatic HTTPS ingress configuration
- **Developer Console**: Visual pipeline monitoring

## 🔗 Related Resources

- [OpenShift Pipelines Documentation](https://docs.openshift.com/container-platform/latest/cicd/pipelines/understanding-openshift-pipelines.html)
- [Tekton Documentation](https://tekton.dev/docs/)
- [Source-to-Image (S2I)](https://docs.openshift.com/container-platform/latest/builds/build-strategies.html#build-strategy-s2i_build-strategies)
- [Original Pacman Application](https://github.com/abass0/pacman)

## 📄 License

This demo is based on the [Pacman game by Ivan Font](https://github.com/font/pacman) (GPLv3).

## 🤝 Contributing

Improvements and suggestions welcome! This is a demo repository designed for pre-sales presentations.

---

**Ready to demo?** Run `./deploy-demo.sh` and show the power of OpenShift! 🚀
