# Retail Platform — Architecture

Production-grade internal developer platform for the AWS retail sample app (5 services:
`ui` Spring, `catalog` Go, `cart`/`orders` Java, `checkout` Node 20), built as a
DevOps/GitOps showcase.

![Overview](docs/images/platform-overview.png)

## Principles

1. **Everything is code** — infrastructure (Terraform), delivery (GitHub Actions), platform
state (ArgoCD), policy-shaped defaults (Helm values per environment).
2. **Security gates in the pipeline, not in the review** — secrets, SAST, dependency and image
scans all run before an image can be pushed; signing is mandatory.
3. **Promotion by pull, not by push** — CI commits a new image tag to `retail-gitops`; ArgoCD
pulls the desired state. Nothing reaches the cluster outside GitOps.
4. **Advisory AI, never autonomous** — agents comment and open drafts; humans decide.
5. **Explicit over abstracted** — Terraform modules are hand-written rather than community
modules; all resource behavior is visible in-repo, with no hidden module logic.

## Repository map

| Repo | Role | State |
| --- | --- | --- |
| [retail-app](https://github.com/Maddu-dev/retail-app) | Source, CI, scans, image promotion, AI reviewer caller | ✅ green (5/5 services) |
| [retail-gitops](https://github.com/Maddu-dev/retail-gitops) | Helm charts, env values, ArgoCD apps, ESO store, dev-deps | ✅ chart-ci green |
| [retail-platform](https://github.com/Maddu-dev/retail-platform) | Terraform modules + `live/dev` root | ✅ code-complete, awaiting account |
| [retail-deployment-agent](https://github.com/Maddu-dev/retail-deployment-agent) | Agentic workflows: prompts, standards, reusable AI jobs | 🔶 PR reviewer wired (parked on provider quota) |

## Delivery pipeline

![CI](docs/images/ci-pipeline.png)

Reusable workflow (`ci-reusable.yml`) called once per service. Four gates — Gitleaks,
SonarCloud (reporting), Trivy filesystem, Trivy image scan on the built image — then
push to Docker Hub (`apsfl/retail-*`), Cosign keyless signing, and a **promotion job** that
uses a fine-grained PAT (`GITOPS_PAT`, contents:write on `retail-gitops` only) to bump the
image tag in `envs/dev/<svc>.yaml`. `retail-gitops` runs its own `chart-ci` on that commit.
Stage/prod tags move by PR, never by CI.

## GitOps & progressive delivery

![GitOps](docs/images/gitops-flow.png)

- **ArgoCD (app-of-apps)** — a single root `Application` (`argocd/root.yaml`,
sync-wave −1) manages 20 child Applications from the `argocd/apps/` directory
(recurse, prune, selfHeal). Only the root is applied by hand; children are
git-managed from then on. Platform bootstrap (wave 0) + 4 dev dep-apps +
5 services × {dev, stage, prod}; an ApplicationSet at 2+ services remains a
documented graduation path.
- **Blue-green via Argo Rollouts** — ArgoCD alone cannot do blue-green. Dev runs plain
Deployments; stage rehearses automated blue-green; prod runs Rollouts with
`autoPromotionEnabled: false` (a human promotes).
- **Message safety for blue-green** (`orders` is the async consumer): active-color-only
consumption via `RETAIL_ORDERS_MESSAGING_PROVIDER`, Redis SETNX idempotency keys, and DB
unique constraints; north/south safety via atomic Service selector flips, `preStop`
drains, and expand/contract migrations.

## Terraform

![Terraform](docs/images/terraform-waves.png)

Modules: `bootstrap` (S3 + DynamoDB lock), `vpc`, `eks` (1.33, IRSA — Pod Identity was
considered and rejected for wider ESO/Argo support), `eks-addons` (ALB controller, ESO,
KEDA, Rollouts; Prometheus gated behind `enable_monitoring`), `dynamodb`, `rds`,
`elasticache`, `mq`, `secrets`. Dev applies in **4 waves**; managed datastores are behind
`enable_managed_datastores = false` — the dev data plane is the in-cluster dev-deps bundle
managed by ArgoCD, so dev costs ~$0 in data services.

## Secrets

![Secrets](docs/images/secrets-chain.png)

One contract, two consumers: Terraform writes 7 Secrets Manager keys (random passwords in
prod; dev-known values that **match** the dev-deps Helm passwords); ESO (IRSA-authenticated)
renders them into Kubernetes Secrets. No secret ever touches git, a values file, or an
ArgoCD manifest.

## Application topology

![Topology](docs/images/app-topology.png)

## AIOps

![AIOps](docs/images/aiops-layer.png)

The agent repo is a thin, provider-portable layer: the PR reviewer calls an LLM by plain
REST with the model name externalized (`vars.REVIEW_MODEL`) — a lesson learned when
GitHub Models was retired (2026-07-30) and `gpt-4o`'s own shutdown was scheduled
(2027-01-14). Planned agents (incident analyst, release-risk, remediation) share the same
guardrails: read-only scopes, COMMENT-only events, termination at a human.

## Status & roadmap

| Capability | Status |
| --- | --- |
| CI + scans + signing + promotion | ✅ live, green |
| Helm charts + chart-ci + ArgoCD manifests | ✅ live, green |
| Terraform modules (incl. gated datastores, PagerDuty spec) | ✅ code-complete |
| EKS cluster + ArgoCD runtime | ⏳ awaiting personal AWS account (guardrails first) |
| Blue-green rehearsal on stage | ⏳ post-cluster |
| Observability (Prometheus/Loki/Alertmanager) + PagerDuty wiring | ⏳ gated flag |
| AIOps agents 2–4 | 🔶 designed |

## Design decisions

- **IRSA over Pod Identity** — wider support across ESO/Argo tooling at module-writing time;
Pod Identity is the documented upgrade path.
- **Argo Rollouts alongside ArgoCD** — ArgoCD is a sync engine; blue-green needs rollout
orchestration (active/preview Services, analysis, abort).
- **Stage/prod promotion via reviewed PRs only** — dev tag bumps are automated by CI;
stage/prod move only through PRs into `retail-gitops`.
- **Secrets: Terraform → Secrets Manager → ESO → pod** — never in git, values files, or
ArgoCD manifests.
- **LLM behind a thin REST seam** — model name externalized (`vars.REVIEW_MODEL`) because
provider churn is real (GitHub Models retired 2026-07-30; the gpt-4o shutdown was
scheduled for 2027-01-14). Swapping providers is a config change, not an architecture
change.
- **Blue-green message safety** — active-color-only consumption, Redis SETNX idempotency
keys, DB unique constraints; traffic mirroring deliberately deferred.