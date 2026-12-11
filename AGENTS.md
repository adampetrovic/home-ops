# AGENTS.md

> Always-loaded instructions for AI coding agents working in this repository.

## How Pi Uses This File

Pi concatenates this file into the startup prompt. Keep it high-signal: critical rules live here, while detailed procedures live under `docs/agent/`. When a task matches one of the read gates below, read the linked doc before editing.

## Repository Snapshot

This is the `home-ops` GitOps repository for a 5-node bare-metal Talos Linux Kubernetes cluster. Flux CD reconciles everything from Git. Key technologies: Talos Linux, Kubernetes, Flux CD, Helm, Kustomize, 1Password External Secrets, Rook-Ceph, Kopiur, Renovate, Cilium, Envoy Gateway.

## Operating Contract

- Use **Jujutsu (`jj`)** for all version-control operations. Do not use `git` directly in this repo.
- For `fix:` and `chore:` jj commits, add a concise one-line body explaining *why* where useful, for example `Why: avoid paging on brittle cause-based Talos log patterns`.
- Never commit plaintext secrets. Use ExternalSecrets backed by 1Password. Don't add SOPS-encrypted files.
- Make all lasting cluster changes via Git-tracked manifests and Flux reconciliation. Never fix or configure live resources by hand: no `kubectl apply/edit/patch/annotate/label/set`, `kubectl rollout restart`, or Helm CLI changes meant to persist.
- Temporary operational steps don't need a Git commit, for example scaling a workload down and back up, suspending and resuming a Flux object during a migration, a one-off Kopiur snapshot or maintenance run, or deleting a stuck pod. Say what you did, and finish with the live state matching Git again and no residue.
- Express app-template releases only through app-template values (`controllers`, `probes`, `persistence`, `route`, and so on). Never patch their rendered output with Kustomize patches or `postRenderers`.
- A break-glass live change needs the operator's explicit approval for that specific change. In the same session, land the equivalent in Git or revert it, and remove its residue: `kubectl.kubernetes.io/last-applied-configuration` annotations, stray `managedFields` managers, and `kubectl.kubernetes.io/restartedAt` stamps. Removing such residue is itself a live change that needs approval.
- Talos machine configs are rendered natively from `talos/*.yaml.j2` and `talos/nodes/**`; do not commit rendered machine configs or talosconfig output.
- Never check application source code into this repository alongside deployments. Application code belongs in its own source repo and must be deployed here as a pre-built immutable container image.
  Accepted exceptions: Paperless's `post_consume.py` hook (ConfigMap) and Bazarr's subcleaner (git-sync pinned to an upstream commit that Renovate updates by PR). Don't flag them in reviews or add others without the operator's approval.
- All workloads must be represented by HelmRelease resources, normally using the `app-template` OCIRepository. Do not add raw Deployments, StatefulSets, DaemonSets, or CronJobs.
- Container images must include both tag and digest, and Docker Hub images must use `mirror.gcr.io` rather than `docker.io`.
- Use Gateway API routes only. Do not add legacy `Ingress` resources.
- Validate changed YAML/JSON files that declare schemas before reporting completion.
- Preserve `dependsOn` chains and be cautious with `prune: true`; removing resources from Git deletes them from the cluster.
- When deleting a persistent app, explicitly ask whether to delete its Kopiur backups too. If yes, delete both `${APP}-nfs` and `${APP}-r2` Snapshot CRs before removing policies/schedules from Git so normal `deletionPolicy: Delete` removes underlying Kopia data; policy/schedule deletion itself defaults to retaining backups. Discovered snapshots are forced to `Retain` and require adoption or direct Kopia deletion before repository data is removed.
- When deleting a Postgres-backed app, explicitly ask whether to drop its role and database too. Its `DatabaseRole`/`Database` CRs use `retain`, so removing them from Git leaves the data. To drop it, set `ensure: absent` on the `Database` and `databaseRoleReclaimPolicy: delete` on the `DatabaseRole` (roles don't support `ensure: absent`), push, then remove the files once CNPG reports the database gone.
- Ask for confirmation before destructive or live-impacting operations such as cluster mutations, secret changes, production database work, node rollouts, or service restarts.

## Required Read Gates

Read the relevant doc before making non-trivial changes:

- Application deployment, HelmRelease, PVC, Kopiur, ExternalSecret, PostgreSQL role/database provisioning, or app add/remove: `docs/agent/app-deployments.md`
- HTTPRoute, Envoy Gateway, Authelia, Cloudflare Tunnel, app exposure, public app network containment: `docs/agent/routing.md`
- 1Password, formatting, schema validation, Renovate conventions: `docs/agent/secrets-standards-renovate.md`
- PRs, jj workflow, Flux reconciliation, debugging commands, post-merge cleanup: `docs/agent/operations.md`
- Talos, node upgrades, storage, networking, load balancers, Talos logs, observability platform: `docs/agent/platform.md`
- Talos or Kubernetes upgrades through Tuppr (hooks, health checks, silences, pre/post checks): `docs/UPGRADE.md`
- Removing or replacing a node, or reinstalling one on new hardware or disks: `docs/NODE-REPLACEMENT.md`
- Kopiur CLI operations, scheduled backup checks, manual snapshots, backup browsing, or restore diagnostics: `.pi/skills/kopiur/SKILL.md`
- Unsure where to start: `docs/agent/README.md`

## Common Repository Layout

- `kubernetes/apps/<namespace>/<app>/` — Flux-managed applications
- `kubernetes/components/` — reusable Kustomize components, including Kopiur, Authelia proxy, and common vars
- `kubernetes/flux/cluster/` — top-level Flux Kustomization
- `talos/*.yaml.j2` and `talos/nodes/**` — native Talos machine config templates
- `talos/inventory.yaml` — node-to-management-IP mapping for Talos tasks
- `.justfile` plus module `mod.just` files — just automation recipes

## Quick App Rules

- App directories use `ks.yaml` plus `app/kustomization.yaml` and `app/helmrelease.yaml`.
- Persistent apps use the Kopiur backup component and set `APP` to the exact PVC name being protected; new PVCs restore from `${APP}-nfs` by default via Kopiur `dataSourceRef`.
- The first backed-up app in any namespace (new, or existing but never backed up) also needs `../../components/kopiur/secret` in the namespace `kustomization.yaml` and the namespace in `allowedNamespaces` of both ClusterRepositories. Check before adding the backup component; see "First Kopiur backup in a namespace" in `docs/agent/app-deployments.md`.
- Kopiur cache capacity is independent of source PVC size: set `KOPIUR_CACHE_CAPACITY` (default `5Gi`) rather than increasing `KOPIUR_CAPACITY`. Kopiur grows an existing persistent cache PVC when the capacity rises, but never shrinks one. To shrink a cache or move it to another storage class, obtain operator approval once the policy reflects the change, verify no pods reference the cache claims, and delete only the controller-owned cache PVCs so the next backup recreates them. Never delete source PVCs or backups, or add app-managed cache PVC manifests to bypass Kopiur ownership. Verify recreated PVC capacity and a successful backup.
- Secrets come from the `onepassword-connect` ClusterSecretStore via ExternalSecret.
- PostgreSQL app connection strings use `postgres://<user>:<pass>@postgres-rw.database.svc.cluster.local/<db>`.
- Provision Postgres roles and databases with CloudNativePG `DatabaseRole` and `Database` CRs (`retain` reclaim policies) in a per-app `db/` directory deployed to the `database` namespace by an `<app>-db` Flux Kustomization. Do not use the `postgres-init` init container, and never give app namespaces the CNPG superuser password.
- App names are lowercase hyphenated and match Flux Kustomization and HelmRelease names.

## Quick Routing Rules

- Internal-only apps route through `network/envoy-internal` and `petrovic.network`.
- Public apps route through `network/envoy-external` and `${SECRET_PUBLIC_DOMAIN}` via Cloudflare Tunnel.
- Authelia-protected apps add the `components/authelia-proxy` component to the app-level `kustomization.yaml`.
- If adding Authelia in a new namespace, update `kubernetes/apps/security/authelia/app/referencegrant.yaml`.
- Every internet-facing pod (any `envoy-external` route, or otherwise reachable from the internet) sets pod label `policy.petrovic.network/public-app: "true"` and `automountServiceAccountToken: false`. That limits it to cluster DNS and the public internet; allow each private dependency (database, cache, other apps, SMTP) explicitly in the app's own `app/networkpolicy.yaml`. When adding a dependency to a public app, update that file or the app will be blocked. See "Public App Containment" in `docs/agent/routing.md`.
  Accepted exception: Kritika's serve pod keeps its service-account token, because it creates the runner Jobs, and its upstream chart renders its private egress rules. Don't flag it in reviews or add others without the operator's approval.

## Quick Formatting and Validation

- YAML uses `---`, 2-space indentation, LF endings, and final newlines.
- Include schema comments where applicable.
- Shell scripts use `#!/usr/bin/env bash`, `set -Eeuo pipefail`, and 4-space indentation.
- For schema-backed YAML/JSON, run `uvx check-jsonschema --schemafile <schema-url> <file>` unless a project-specific validator is more appropriate.
- After changing anything under `kubernetes/`, run `just kube test` to render the cluster offline with flate.

## Quick Operational Notes

- Flux reconciles from `main` and polls it every minute; there is no webhook. To skip the wait after a push or merge, run `flux reconcile source git flux-system -n flux-system`: Flux fetches `main` at once and every Kustomization picks up the new revision.
- Use `kubectl kopiur` for Kopiur backup status, snapshot, log, browse, maintenance, suspend/resume, and restore operations; read `.pi/skills/kopiur/SKILL.md` before using it.
- CI checks are useful but not a default merge gate unless the user explicitly asks to wait.
- GitHub PRs in this repo only allow rebase merges; use `gh pr merge --rebase --delete-branch --admin` and do not try squash or merge commits. Only the operator may update `main`, so every merge is an admin bypass that also skips the required statuses: confirm `Kritika / Review` and `Flux Local - Success` passed on the head commit first. See "Repository Settings" in `docs/agent/operations.md`.
- After Talos or Kubernetes rollouts, verify LoadBalancer/BGP endpoint sanity for services using `externalTrafficPolicy: Local`.

## High-Priority Warnings

- Never commit unencrypted secrets or derived secret values.
- Never leave a hand-applied change running. An approved live fix must end up in Git, as app-template values for app-template releases, or be reverted, with its residue removed.
- Never deploy app source from ConfigMaps or build application code at container startup.
- Never use `docker.io` directly; use `mirror.gcr.io` for Docker Hub images.
- Never commit rendered Talos machine configs or Talos client configs.
