# Pacman Demo - Quick Reference Card

## 🎯 One-Page Demo Cheat Sheet

### Pre-Demo Setup (10 minutes)

```bash
# 1. Deploy everything
./deploy-demo.sh

# 2. Configure GitHub webhook
# URL: https://<from-script-output>
# Type: application/json
# Event: push

# 3. Open browser tabs
echo "DEV:  https://$(oc get route pacman -n dev -o jsonpath='{.spec.host}')"
echo "QA:   https://$(oc get route pacman -n qa -o jsonpath='{.spec.host}')"
echo "PROD: https://$(oc get route pacman -n prod -o jsonpath='{.spec.host}')"

# 4. Open OpenShift Console
# Navigate to: Pipelines → PipelineRuns
```

---

## 🎬 Demo Script (15 minutes)

### Part 1: Show Infrastructure (3 min)

```bash
# Show namespaces
oc get ns | grep -E 'pacman|dev|qa|prod'

# Show pipeline components
oc get pipelines,tasks -n pacman

# Show deployments
oc get deploy -n dev
oc get deploy -n qa
oc get deploy -n prod
```

**Talk Track:**
> "Four namespaces: pacman for CI/CD, dev/qa/prod for environments.
> Pipeline uses reusable Tekton tasks.
> Each environment has different configs - dev uses latest images, prod has 3 replicas with persistent storage."

### Part 2: Show Current State (2 min)

**Browser:**
- Show all three URLs - all have **red theme**
- Play game briefly in dev

**Talk Track:**
> "Application running in all three environments. Same image, different configurations."

### Part 3: Make Code Change (2 min)

```bash
# In local pacman repo
sed -i 's/#c80a0a/#0a7ac8/g' public/pacman-canvas.css
sed -i 's/#c00202/#0270c0/g' public/pacman-canvas.css

git add public/pacman-canvas.css
git commit -m "Demo: Blue theme"
git push origin main
```

**Talk Track:**
> "Simple visual change - red to blue. Watch what happens when I push to git..."

### Part 4: Watch Pipeline (5 min)

**OpenShift Console:**
- Show new PipelineRun appear
- Click on running pipeline
- Show each task executing:
  1. ✅ fetch-repository
  2. ✅ build-image (watch S2I build)
  3. ✅ tag-for-dev
  4. ✅ deploy-to-dev

**Talk Track:**
> "Webhook triggered automatically. S2I builds container - no Dockerfile needed.
> Image pushed to internal registry. Tagged for dev. Deployed to dev environment."

**Browser:**
- Refresh dev URL → **BLUE THEME!**
- QA and Prod still red

**Talk Track:**
> "Dev deployed automatically. QA and Prod unchanged - we control promotions."

### Part 5: Promote to QA (2 min)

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

**Talk Track:**
> "Manual promotion to QA. Same image, different tag. No rebuild."

**Browser:**
- Watch QA deployment update
- Refresh QA URL → **BLUE THEME!**

### Part 6: Promote to Production (1 min)

```bash
# Quick tag and deploy
oc tag pacman/pacman:qa-v1.0.0 pacman/pacman:prod-v1.0.0 -n pacman
oc set image deployment/pacman pacman=image-registry.openshift-image-registry.svc:5000/pacman/pacman:prod-v1.0.0 -n prod
```

**Talk Track:**
> "Production promotion - manual gate for safety. Rolling update with zero downtime."

**Browser:**
- Refresh Prod URL → **BLUE THEME!**
- All environments synchronized

---

## 💬 Key Demo Talking Points

### OpenShift Differentiators

| Feature | Benefit |
|---------|---------|
| **S2I Builds** | No Dockerfile, automatic CVE patching |
| **ImageStreams** | Built-in registry, tag promotion |
| **Integrated Pipelines** | Native Tekton, no external CI needed |
| **Routes** | Auto HTTPS, no Ingress config |
| **Developer Console** | Visual pipeline monitoring |

### Business Value

✅ **Faster Time to Market**: Automated pipeline, minutes not hours
✅ **Reduced Risk**: Tested promotions, not manual deployments
✅ **Cost Savings**: One build, multiple deployments
✅ **Compliance**: Full audit trail via Git + pipeline logs
✅ **Scalability**: Same pattern for 100s of microservices

---

## 🐛 Quick Troubleshooting

### Pipeline Not Starting
```bash
# Check EventListener
oc get pods -n pacman | grep el-pacman
oc logs -l eventlistener=pacman-webhook-listener -n pacman
```

### Build Failing
```bash
# Check build logs
oc logs -f build/pacman-1 -n pacman
```

### Deployment Not Updating
```bash
# Check image exists
oc get istag pacman:dev -n pacman

# Check deployment status
oc rollout status deployment/pacman -n dev

# Force rollout
oc rollout restart deployment/pacman -n dev
```

### Pods CrashLooping
```bash
# Check pod logs
oc logs deployment/pacman -n dev

# Common issue: MongoDB not ready
oc get pods -n dev | grep mongodb
```

---

## 🎨 Color Change Quick Reference

**Original (Red):**
- `#c80a0a` (primary red)
- `#c00202` (secondary red)

**Demo Variations:**

| Theme | Primary | Secondary |
|-------|---------|-----------|
| Blue | `#0a7ac8` | `#0270c0` |
| Green | `#0ac85a` | `#02c050` |
| Purple | `#8a0ac8` | `#7002c0` |
| Orange | `#ff8c00` | `#ff6602` |

**Quick Change Command:**
```bash
# Blue
sed -i 's/#c80a0a/#0a7ac8/g; s/#c00202/#0270c0/g' public/pacman-canvas.css

# Green
sed -i 's/#c80a0a/#0ac85a/g; s/#c00202/#02c050/g' public/pacman-canvas.css
```

---

## 📋 Environment Comparison

| Aspect | Dev | QA | Prod |
|--------|-----|----|----- |
| **Replicas** | 1 | 2 | 3 |
| **Image Tag** | `dev` | `qa-vX.X.X` | `prod-vX.X.X` |
| **Storage** | Ephemeral | Ephemeral | Persistent (10Gi) |
| **CPU Request** | 100m | 200m | 500m |
| **Memory Request** | 128Mi | 256Mi | 512Mi |
| **Auto-Deploy** | ✅ Yes | ❌ Manual | ❌ Manual |
| **Anti-Affinity** | ❌ No | ❌ No | ✅ Yes |

---

## 🚀 Post-Demo Extensions

### Show Advanced Features

**1. Pipeline Metrics**
```bash
# Show pipeline run history
tkn pipelinerun list -n pacman

# Show task execution time
tkn pipelinerun describe <name> -n pacman
```

**2. Image Promotion History**
```bash
# Show all image tags
oc describe is/pacman -n pacman
```

**3. RBAC Demo**
```bash
# Show cross-namespace permissions
oc describe rolebinding pipeline-deployer -n dev
```

**4. High Availability**
```bash
# Show pod distribution (prod)
oc get pods -n prod -o wide
```

### Upsell Opportunities

> **"This is just the beginning. OpenShift offers:"**
> - **Advanced Cluster Management (ACM)**: Deploy to 100s of clusters
> - **Service Mesh**: Traffic shaping, A/B testing, circuit breakers
> - **Serverless**: Scale to zero, event-driven architectures
> - **GitOps (Argo CD)**: Full declarative deployments
> - **Security (ACS)**: Automated vulnerability scanning, policy enforcement

---

## 🧹 Clean Up

```bash
./cleanup-demo.sh
```

---

**Print this page for live demos!** 📄
