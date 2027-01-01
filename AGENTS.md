# home-ops

GitOps repository for a 5-node bare-metal Talos Linux Kubernetes cluster. Flux CD reconciles everything from `main`. The repository is public.

## Read before editing

Read the matching doc before a non-trivial change. `docs/agent/README.md` is the index.

- Apps, HelmRelease, PVCs, Kopiur, ExternalSecrets, CNPG roles and databases: `docs/agent/app-deployments.md`
- HTTPRoute, Envoy Gateway, Authelia and OIDC, Cloudflare Tunnel, public app containment: `docs/agent/routing.md`
- 1Password, YAML style, schema validation, Renovate: `docs/agent/secrets-standards-renovate.md`
- jj, PRs, just recipes, Flux, debugging: `docs/agent/operations.md`
- Talos, storage, networking, observability: `docs/agent/platform.md`
- Talos or Kubernetes upgrades: `docs/UPGRADE.md`. Node replacement: `docs/NODE-REPLACEMENT.md`

## Working in a session

- In a non-interactive shell, run `eval "$(mise env)"` first, or `just`, `flux` and `flate` are not found.
- Run `just kube login` in the background before the first `kubectl` call, and again if one hangs. Relay any device-code URL it prints and wait. Do not fetch a break-glass kubeconfig unless Authelia itself is down.
- After changing anything under `kubernetes/`, run `just kube test`. Validate changed schema-backed files with `uvx check-jsonschema --schemafile <schema-url> <file>`.
- To land a change, commit it, run `jj git fetch` and `jj bookmark set main -r <change>`, then ask the operator to run `! jj git push -b main`. Push yourself only when told to. After the push, run `flux reconcile source git flux-system -n flux-system` and watch the rollout to Ready.
- Merge a PR only with `gh pr merge <number> --rebase --delete-branch --admin`, after confirming `Kritika / Review` and `Flux Local - Success` passed on its head. The admin bypass skips both.
- During an outage, propose the quickest reversible fix in one line and apply it once approved; diagnose afterwards. A service has recovered only once it outlasts the interval at which it failed.
- Do not copy app data or databases out of pods. Read the app's docs or source, or ask first and say exactly what you will read.

## Rules

- Use `jj` only. Do not run `git` directly here.
- Never commit plaintext secrets or derived secret values. Use ExternalSecrets from the `onepassword-connect` ClusterSecretStore. Do not add SOPS-encrypted files.
- Keep public domains and Cloudflare IDs out of Git as `${SECRET_*}` variables. Internal `petrovic.network` names and LAN IPs may be literal.
- Make every lasting cluster change through Git and Flux. Never `kubectl apply/edit/patch/annotate/label/set` or `rollout restart`, and never change Helm releases by hand.
- Temporary steps need no commit: scaling down and up, suspending and resuming a Flux object, a one-off Kopiur snapshot, deleting a stuck pod. Say what you did and leave the live state matching Git.
- A break-glass live change needs the operator's approval for that change. Land it in Git or revert it in the same session. Then, with approval, remove its residue: `last-applied-configuration` annotations, stray `managedFields` managers and `restartedAt` stamps.
- Ask before destructive or live-impacting operations: cluster mutations, secret changes, production database work, node rollouts, service restarts.
- Represent every workload as a HelmRelease, normally from the `app-template` OCIRepository. No raw Deployments, StatefulSets, DaemonSets or CronJobs.
- Configure app-template releases only through their values. Never patch rendered output with Kustomize patches or `postRenderers`.
- Pin images by tag and digest. Use `mirror.gcr.io` for Docker Hub images, never `docker.io`.
- Use Gateway API routes only. No `Ingress` resources.
- Every internet-facing pod sets label `policy.petrovic.network/public-app: "true"` and `automountServiceAccountToken: false`, and allows each private dependency in its own `app/networkpolicy.yaml`.
- Never check application source into this repo, serve it from ConfigMaps or build it at container startup. Deploy a pre-built image from the app's own repo.
- Render Talos machine configs from `talos/*.yaml.j2` and `talos/nodes/**`. Never commit rendered machine configs or talosconfig.
- Preserve `dependsOn` chains. With `prune: true`, removing a resource from Git deletes it from the cluster.
- Before removing a persistent or Postgres-backed app, ask whether its Kopiur backups and its database should go too.

## Accepted exceptions

Do not flag these in reviews, and add no others without the operator's approval.

- Paperless's `post_consume.py` hook ships in a ConfigMap.
- Bazarr's subcleaner comes from git-sync pinned to an upstream commit that Renovate updates by PR.
- Kritika's serve pod is public but keeps its service-account token to create runner Jobs, and its upstream chart renders its private egress rules.
