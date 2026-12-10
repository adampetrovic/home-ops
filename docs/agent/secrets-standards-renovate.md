# Secrets, Standards, and Renovate

Read this before touching secrets, encrypted files, schema-backed YAML/JSON, formatting-sensitive files, or Renovate-managed dependencies.

## Secret Management

- All secrets live in the 1Password vault `k8s` and reach the cluster through ExternalSecrets on the `onepassword-connect` ClusterSecretStore. Don't add SOPS-encrypted files.
- Never commit unencrypted secrets or derived secret values.
- Cluster-wide Flux substitution variables come from the 1Password item `cluster-secrets` via the `cluster-vars` ExternalSecret in `kubernetes/components/common/vars/externalsecret.yaml`. `cluster-apps` substitutes them into every Kustomization via `postBuild.substituteFrom`.
- Internal hostnames, LAN IPs and `TZ` are written literally. Keep private public domains and Cloudflare IDs in `${SECRET_*}` variables.
- Bootstrap seeds the secrets the cluster needs before External Secrets runs (`bootstrap/kustomize/home`, rendered with `op inject`): the Connect credentials, `flux-system/cluster-vars` and the wildcard TLS certificate. `just bootstrap secrets` re-runs only that step, for example to recover from a revoked Connect token.
- Connect's own credentials are kept in sync after bootstrap by the `onepassword-connect-credentials` ExternalSecret. When rotating them, update the `1password` item and revoke the old token only after the new one has synced.

## YAML Formatting

- Indent with 2 spaces, never tabs.
- Use LF line endings and final newlines.
- Start YAML files with `---`.
- Include schema comments where applicable:

```yaml
# yaml-language-server: $schema=https://json.schemastore.org/kustomization
```

## Schema Validation

When changing YAML/JSON files that declare a schema, validate the changed file before reporting completion.

Use direct schema checks when no project validator is available:

```bash
uvx check-jsonschema --schemafile <schema-url> <file>
```

If validation fails, fix the manifest and re-run validation.

## Render Validation

When changing anything under `kubernetes/`, run `just kube test` before reporting completion. It renders every Kustomization and HelmRelease offline with flate, so it catches what a schema check cannot: a value the chart's schema rejects, a template that errors, a Kustomization that does not build. `just kube diff` shows what the change does to the rendered manifests. `docs/agent/operations.md` describes both.

## Shell Scripts

- Use `#!/usr/bin/env bash`.
- Use `set -Eeuo pipefail`.
- Indent with 4 spaces.

## Naming Conventions

- App names are lowercase and hyphen-separated, for example `home-assistant`.
- Kubernetes labels follow `app.kubernetes.io/name: <app-name>`.
- Flux Kustomization names match app directory names.
- HelmRelease names match app directory names.

## Renovate

Renovate runs hourly and manages dependency updates.

Key conventions:

- Container images include digest pinning: `tag: v1.0.0@sha256:...`.
- Talos/Kubernetes upgrade versions use annotated comments for Renovate detection, as in `kubernetes/apps/system-upgrade/tuppr/upgrades/talosupgrade.yaml` (and `kubernetesupgrade.yaml` with `ghcr.io/siderolabs/kubelet`):

```yaml
spec:
  talos:
    # renovate: datasource=docker depName=ghcr.io/siderolabs/talos
    version: v1.14.2
```

- The Talos installer image in `talos/nodes/**` (`factory.talos.dev/metal-installer/{{ schematic }}:vX.Y.Z`) has no annotation; the "Process Talos Image Factory installer tags" custom manager in `.renovate/customManagers.json5` tracks it as `ghcr.io/siderolabs/talos`. Kubernetes component images in `talos/*.yaml.j2` are tracked by the "Process Kubernetes image tags" custom manager.

- Standalone bootstrap CRD inventories use Renovate-managed `version` fields plus `urlTemplate`; bootstrap derives the consumed URL from the version.
- Renovate config lives in `.renovaterc.json5` and `.renovate/`.
- `matchPackageNames` matches a dependency's `packageName`, not the name written in Git. `registryAliases` maps `mirror.gcr.io` to `docker.io`, so rules name `mirror.gcr.io/foo/bar` as `docker.io/foo/bar`; PR titles still show the `mirror.gcr.io` name.
- Semantic commits are enforced, for example `feat(container)!:`, `fix(helm):`, `chore(container):`.
- flate is pinned in three places: the action in `.github/workflows/flate.yaml`, `.mise.toml` and the `tools` of `.kritika.yaml`. The `flate` group in `.renovate/groups.json5` updates them in one pull request, which never auto-merges.

### Release-age wait

Renovate opens a pull request only once a release is at least 48 hours old.

- GHCR, Quay, `registry.k8s.io` and most other registries here report no release date. So by default Renovate pushes the branch when it first sees an update and opens the pull request 48 hours after the branch's last commit (`prCreation: "not-pending"` and `prNotPendingHours` in `.renovaterc.json5`). A newer release or a rebase restarts the wait.
- That wait holds only while a Renovate branch without a pull request has no checks. Don't add a workflow that runs on pushes to `renovate/**` branches: the pull request would open as soon as its checks finish.
- GitHub Actions and mise tools come from GitHub, which reports release dates, so they use `minimumReleaseAge` and get a pull request as soon as the release is old enough.
- A rule that sets `minimumReleaseAge` must also set `prCreation: "immediate"`, or its pull request never opens.
- `kube-prometheus-stack` is exempt. Its weekly schedule and the wait can't combine, because the chart releases almost daily and each release restarts the wait.
- Waiting updates are listed under "Pending Status Checks" on the Dependency Dashboard. Tick one to open its pull request straight away.

### Auto-merge

Renovate auto-merges only the updates `.renovate/autoMerge.json5` names: GitHub Actions (patch, minor and digest, after a release-age wait), `kube-prometheus-stack` patch and minor updates (raised weekly, before 6am on Monday), digest updates of `home-operations` images, and Grafana dashboard revisions (`.renovate/grafanaDashboards.json5`). The operator merges everything else.

- The `main` ruleset requires the `Kritika / Review` and `Flux Local - Success` statuses. It requires no approval, so an auto-merge update merges as soon as both pass.
- Kritika reviews every pull request except forks, and approves one when its review is clean. Its approval and its risk rating are advice: they merge nothing, and the status passes whatever the score.
- Kritika never approves a pull request that changes `.kritika.yaml` or another file that configures it.
- To auto-merge another package, add a `packageRules` entry with `automerge: true` to `.renovate/autoMerge.json5`.
- Kritika's review procedure for updates is the `reviewing-pull-requests` skill under `.agents/skills/`, which `.kritika.yaml` loads into every review.
