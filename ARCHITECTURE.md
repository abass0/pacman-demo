# Pacman OpenShift Demo - Architecture Diagrams

## High-Level Architecture

```
┌──────────────────────────────────────────────────────────────────────────┐
│                                                                          │
│                        DEVELOPER WORKSTATION                            │
│                                                                          │
│  ┌────────────────────┐         ┌──────────────────────┐              │
│  │  Git Repository    │         │   Web Browser         │              │
│  │  (GitHub)          │         │   (Demo Viewing)      │              │
│  └────────┬───────────┘         └──────────────────────┘              │
│           │ git push                                                    │
└───────────┼─────────────────────────────────────────────────────────────┘
            │
            │ HTTPS POST (webhook)
            ▼
┌──────────────────────────────────────────────────────────────────────────┐
│                         OPENSHIFT CLUSTER                                │
│                                                                          │
│  ┌────────────────────────────────────────────────────────────────────┐ │
│  │                    PACMAN NAMESPACE (CI/CD)                        │ │
│  │                                                                    │ │
│  │  ┌──────────────┐    ┌─────────────────────────────────────┐    │ │
│  │  │ EventListener│───▶│  Tekton Pipeline                    │    │ │
│  │  │   (Route)    │    │  ┌────────┐ ┌────────┐ ┌────────┐  │    │ │
│  │  └──────────────┘    │  │git-    │ │build-  │ │deploy  │  │    │ │
│  │                       │  │clone   │ │image   │ │to-dev  │  │    │ │
│  │                       │  └────────┘ └────┬───┘ └────────┘  │    │ │
│  │                       └───────────────────┼──────────────────┘    │ │
│  │                                           │                       │ │
│  │  ┌──────────────┐    ┌──────────────┐   │                       │ │
│  │  │ BuildConfig  │───▶│ ImageStream  │◀──┘                       │ │
│  │  │ (S2I Node.js)│    │   (Registry) │                           │ │
│  │  └──────────────┘    └──────┬───────┘                           │ │
│  │                              │                                   │ │
│  └──────────────────────────────┼───────────────────────────────────┘ │
│                                 │                                     │
│                   Image Tags:   │  latest, dev, qa-vX, prod-vX       │
│                                 │                                     │
│         ┌───────────────────────┼────────────────────────┐           │
│         │                       │                        │           │
│         ▼                       ▼                        ▼           │
│  ┌────────────────┐      ┌────────────────┐      ┌────────────────┐ │
│  │ DEV NAMESPACE  │      │ QA NAMESPACE   │      │ PROD NAMESPACE │ │
│  │                │      │                │      │                │ │
│  │ ┌────────────┐ │      │ ┌────────────┐ │      │ ┌────────────┐ │ │
│  │ │ Deployment │ │      │ │ Deployment │ │      │ │ Deployment │ │ │
│  │ │ replicas: 1│ │      │ │ replicas: 2│ │      │ │ replicas: 3│ │ │
│  │ └──────┬─────┘ │      │ └──────┬─────┘ │      │ └──────┬─────┘ │ │
│  │        │       │      │        │       │      │        │       │ │
│  │ ┌──────▼─────┐ │      │ ┌──────▼─────┐ │      │ ┌──────▼─────┐ │ │
│  │ │  Service   │ │      │ │  Service   │ │      │ │  Service   │ │ │
│  │ └──────┬─────┘ │      │ └──────┬─────┘ │      │ └──────┬─────┘ │ │
│  │        │       │      │        │       │      │        │       │ │
│  │ ┌──────▼─────┐ │      │ ┌──────▼─────┐ │      │ ┌──────▼─────┐ │ │
│  │ │   Route    │ │      │ │   Route    │ │      │ │   Route    │ │ │
│  │ │   (HTTPS)  │ │      │ │   (HTTPS)  │ │      │ │   (HTTPS)  │ │ │
│  │ └────────────┘ │      │ └────────────┘ │      │ └────────────┘ │ │
│  │                │      │                │      │                │ │
│  │ ┌────────────┐ │      │ ┌────────────┐ │      │ ┌────────────┐ │ │
│  │ │  MongoDB   │ │      │ │  MongoDB   │ │      │ │  MongoDB   │ │ │
│  │ │(ephemeral) │ │      │ │(ephemeral) │ │      │ │(persistent)│ │ │
│  │ └────────────┘ │      │ └────────────┘ │      │ └──────┬─────┘ │ │
│  └────────────────┘      └────────────────┘      │        │       │ │
│                                                   │ ┌──────▼─────┐ │ │
│                                                   │ │    PVC     │ │ │
│                                                   │ │   10Gi     │ │ │
│                                                   │ └────────────┘ │ │
│                                                   └────────────────┘ │
└──────────────────────────────────────────────────────────────────────────┘
```

## Pipeline Execution Flow

```
┌─────────────────────────────────────────────────────────────────────┐
│                         PIPELINE WORKFLOW                           │
└─────────────────────────────────────────────────────────────────────┘

  GitHub Push
      │
      ▼
┌──────────────────┐
│  EventListener   │ Receives webhook, validates payload
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ TriggerBinding   │ Extracts git-url, git-revision, etc.
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│TriggerTemplate   │ Creates PipelineRun with parameters
└────────┬─────────┘
         │
         ▼
┌────────────────────────────────────────────────────────────────────┐
│                        PIPELINE RUN                                │
│                                                                    │
│  Task 1: fetch-repository                                         │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ • Clone git repo to workspace                               │  │
│  │ • Checkout specified branch/commit                          │  │
│  └────────────────────────┬────────────────────────────────────┘  │
│                           │                                       │
│                           ▼                                       │
│  Task 2: build-image                                              │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ • Trigger BuildConfig (S2I)                                 │  │
│  │ • Node.js 18 builder pulls dependencies                     │  │
│  │ • npm install + build                                       │  │
│  │ • Push image to ImageStream:latest                          │  │
│  └────────────────────────┬────────────────────────────────────┘  │
│                           │                                       │
│                           ▼                                       │
│  Task 3: tag-for-dev                                              │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ • oc tag pacman:latest pacman:dev                           │  │
│  │ • Creates dev-specific image tag                            │  │
│  └────────────────────────┬────────────────────────────────────┘  │
│                           │                                       │
│                           ▼                                       │
│  Task 4: deploy-to-dev                                            │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ • Update dev/deployment image reference                     │  │
│  │ • oc set image deployment/pacman ...                        │  │
│  │ • Trigger rolling update                                    │  │
│  │ • Wait for rollout completion                               │  │
│  └─────────────────────────────────────────────────────────────┘  │
│                                                                    │
│  Result: Dev environment updated with new image                   │
└────────────────────────────────────────────────────────────────────┘
```

## Image Promotion Strategy

```
┌──────────────────────────────────────────────────────────────────┐
│                    IMAGE LIFECYCLE                               │
└──────────────────────────────────────────────────────────────────┘

Build Once:
┌─────────────────┐
│  Source Code    │
│  (Git Commit)   │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  S2I Build      │  Creates immutable container image
└────────┬────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────────┐
│              ImageStream: pacman/pacman                         │
│                                                                 │
│  ┌──────────┐  ┌──────────┐  ┌────────────┐  ┌─────────────┐ │
│  │ :latest  │  │  :dev    │  │ :qa-v1.0.0 │  │:prod-v1.0.0 │ │
│  │          │  │          │  │            │  │             │ │
│  │ SHA256:  │  │ SHA256:  │  │ SHA256:    │  │ SHA256:     │ │
│  │ abc123   │  │ abc123   │  │ abc123     │  │ abc123      │ │
│  └──────────┘  └──────────┘  └────────────┘  └─────────────┘ │
│       │             │              │                │          │
│       └─────┬───────┴──────┬───────┴────────┬───────┘          │
│             │              │                │                  │
└─────────────┼──────────────┼────────────────┼──────────────────┘
              │              │                │
Deploy Many:  │              │                │
              ▼              ▼                ▼
         ┌─────────┐   ┌─────────┐    ┌─────────┐
         │   DEV   │   │   QA    │    │  PROD   │
         └─────────┘   └─────────┘    └─────────┘

Same Image Digest (SHA256) - Different Tags!
```

## RBAC and Security

```
┌──────────────────────────────────────────────────────────────────┐
│                  RBAC ARCHITECTURE                               │
└──────────────────────────────────────────────────────────────────┘

pacman namespace:
┌────────────────────────────────────────────────────┐
│ ServiceAccount: pipeline                           │
│                                                    │
│ Permissions:                                       │
│ • RoleBinding → edit role in dev namespace        │
│ • RoleBinding → edit role in qa namespace         │
│ • RoleBinding → edit role in prod namespace       │
│ • Can: create/update deployments                  │
│ • Can: trigger rollouts                           │
│ • Can: tag images                                 │
└────────────────────────────────────────────────────┘

┌────────────────────────────────────────────────────┐
│ ServiceAccount: tekton-triggers-sa                 │
│                                                    │
│ Permissions:                                       │
│ • Can: create PipelineRuns                        │
│ • Can: read TriggerBindings/TriggerTemplates      │
└────────────────────────────────────────────────────┘

dev/qa/prod namespaces:
┌────────────────────────────────────────────────────┐
│ ServiceAccount: default                            │
│                                                    │
│ Permissions:                                       │
│ • RoleBinding → system:image-puller in pacman ns  │
│ • Can: pull images from pacman ImageStream        │
└────────────────────────────────────────────────────┘
```

## Network Traffic Flow

```
┌──────────────────────────────────────────────────────────────────┐
│                      NETWORK FLOW                                │
└──────────────────────────────────────────────────────────────────┘

External User Request:
┌──────────────┐
│   Browser    │
└──────┬───────┘
       │ HTTPS
       ▼
┌──────────────────┐
│ OpenShift Router │ (HAProxy)
│   (Edge TLS)     │
└──────┬───────────┘
       │ HTTP
       ▼
┌──────────────────┐
│  Service         │ ClusterIP (e.g., pacman.dev.svc:8080)
└──────┬───────────┘
       │
       ▼
┌──────────────────┐
│  Pod(s)          │ (pacman-xxx)
│  Port 8080       │
└──────┬───────────┘
       │ MongoDB connection
       ▼
┌──────────────────┐
│  MongoDB Service │ mongodb.dev.svc:27017
└──────┬───────────┘
       │
       ▼
┌──────────────────┐
│  MongoDB Pod     │
└──────────────────┘

Internal (Pipeline → Deployment):
┌──────────────────┐
│  Pipeline Pod    │
└──────┬───────────┘
       │ oc CLI commands
       ▼
┌──────────────────┐
│  Kubernetes API  │
└──────┬───────────┘
       │
       ▼
┌──────────────────┐
│  Deployment      │ Creates/updates pods
└──────────────────┘
```

## Storage Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                   STORAGE STRATEGY                               │
└──────────────────────────────────────────────────────────────────┘

DEV Environment:
┌────────────────────┐
│  MongoDB Pod       │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│   emptyDir {}      │ Ephemeral - data lost on pod restart
└────────────────────┘

QA Environment:
┌────────────────────┐
│  MongoDB Pod       │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│   emptyDir {}      │ Ephemeral - fresh data for each test cycle
└────────────────────┘

PROD Environment:
┌────────────────────┐
│  MongoDB Pod       │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│ PersistentVolume   │
│ Claim (PVC)        │
│ 10Gi               │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│ PersistentVolume   │
│ (Block Storage)    │
│ EBS/Azure Disk/etc │
└────────────────────┘

Pipeline Workspace:
┌────────────────────┐
│  Pipeline Task     │
└────────┬───────────┘
         │
         ▼
┌────────────────────┐
│ volumeClaimTemplate│ 1Gi ephemeral PVC for source code
└────────────────────┘
```

## Deployment Strategy Comparison

```
┌──────────────────────────────────────────────────────────────────┐
│              ENVIRONMENT CHARACTERISTICS                         │
└──────────────────────────────────────────────────────────────────┘

┌─────────┬──────────────┬──────────────┬──────────────────────┐
│ Feature │     DEV      │      QA      │        PROD          │
├─────────┼──────────────┼──────────────┼──────────────────────┤
│Replicas │      1       │      2       │         3            │
│         │              │              │                      │
│Image Tag│  :dev        │  :qa-vX.X.X  │    :prod-vX.X.X      │
│         │  (latest)    │  (versioned) │    (versioned)       │
│         │              │              │                      │
│Storage  │  ephemeral   │  ephemeral   │  persistent (10Gi)   │
│         │              │              │                      │
│CPU Req  │   100m       │    200m      │       500m           │
│         │              │              │                      │
│Mem Req  │   128Mi      │    256Mi     │       512Mi          │
│         │              │              │                      │
│Deploy   │  automatic   │   manual     │      manual          │
│Trigger  │  (pipeline)  │  (pipeline)  │  (approval gate)     │
│         │              │              │                      │
│Anti-    │      ❌      │      ❌      │         ✅           │
│Affinity │              │              │  (spread pods)       │
│         │              │              │                      │
│Session  │   None       │   None       │    ClientIP          │
│Affinity │              │              │  (10800s timeout)    │
└─────────┴──────────────┴──────────────┴──────────────────────┘
```

## Event-Driven Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                 WEBHOOK → PIPELINE FLOW                          │
└──────────────────────────────────────────────────────────────────┘

1. Developer Action:
   git push origin main

2. GitHub Webhook:
   POST https://el-pacman-webhook-listener-pacman.apps.cluster.com/
   {
     "ref": "refs/heads/main",
     "after": "abc123...",
     "repository": {
       "clone_url": "https://github.com/abass0/pacman",
       "name": "pacman"
     },
     "head_commit": {
       "message": "Change theme to blue"
     }
   }

3. EventListener Receives:
   • Validates GitHub signature (optional)
   • Matches event type (push)
   • Passes to TriggerBinding

4. TriggerBinding Extracts:
   git-url: $(body.repository.clone_url)
   git-revision: $(body.after)
   app-name: pacman

5. TriggerTemplate Creates:
   PipelineRun:
     name: pacman-build-deploy-run-xyz123
     params:
       git-url: https://github.com/abass0/pacman
       git-revision: abc123...

6. Pipeline Executes:
   fetch → build → tag → deploy

7. Result:
   Dev environment updated automatically
```

---

## Component Dependency Graph

```
Creation Order (Dependencies):

1. ┌─────────────────┐
   │  Namespaces     │ No dependencies
   └────────┬────────┘
            │
2.          ├───────┐
   ┌────────▼───────▼─────┐
   │  ServiceAccounts     │ Requires: namespaces
   │  RBAC                │
   └────────┬─────────────┘
            │
3.          ├───────┬───────┐
   ┌────────▼──┐ ┌──▼───────▼──┐
   │ImageStream│ │    Tasks    │ Requires: namespaces, SA
   │BuildConfig│ │  (Tekton)   │
   └────────┬──┘ └──┬──────────┘
            │       │
4.          ├───────┘
   ┌────────▼────────────────┐
   │  Pipeline               │ Requires: Tasks
   └────────┬────────────────┘
            │
5.          │
   ┌────────▼────────────────┐
   │  Triggers               │ Requires: Pipeline, SA
   │  (EventListener, etc)   │
   └─────────────────────────┘

6. ┌─────────────────────────┐
   │  Application Deployments│ Requires: ImageStream (for image reference)
   │  (dev, qa, prod)        │
   └─────────────────────────┘

7. ┌─────────────────────────┐
   │  Initial PipelineRun    │ Builds first image
   └─────────────────────────┘
```

---

This architecture ensures:
- ✅ Separation of concerns (CI/CD vs runtime)
- ✅ Secure cross-namespace operations (RBAC)
- ✅ Immutable image promotion (same SHA, different tags)
- ✅ Progressive environment maturity (dev → qa → prod)
- ✅ Zero-downtime deployments (rolling updates)
- ✅ Automated workflows (webhook-driven)
