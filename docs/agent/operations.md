# Agent Operations

Read this before creating commits, opening/updating PRs, running Flux/debug commands, or doing post-merge cleanup.

## Jujutsu Workflow

This repo uses Jujutsu (`jj`) with a Git backend. Use `jj` commands instead of `git`.

Commit descriptions should include a concise one-line rationale in the body where useful, especially for `fix:` and `chore:` changes:

```text
fix(observability): stop alerting on Talos kernel log patterns

Why: keep paging signals symptom-based instead of brittle cause-based log regexes
```

Prefer change IDs when referencing revisions. Use `jj diff --git` for reviewable diffs.

## Just Automation

Run recipes with `just <module> <recipe> [args...]`.

Talos operations:

```bash
just talos render-config k8s-node-1
just talos validate-all
just talos dry-run-all
just talos apply-node k8s-node-1
just talos upgrade-check
just talos upgrade k8s-node-4  # break-glass only, see docs/UPGRADE.md
just talos fetch-kubeconfig  # break-glass cluster-admin kubeconfig, see "Cluster Access" in docs/agent/platform.md
```

Kubernetes:

```bash
just kube kubeconfig   # add the Authelia OIDC context home-ops to the default kubeconfig
just kube login        # sign in to home-ops with a device code when no local browser is available
just kube delete-failed-pods
just kube validate   # yamllint (kube lint) + kustomize build of every Flux Kustomization path (kube build) + kube test
just kube test       # flate renders every Kustomization and HelmRelease offline and fails on a render error
just kube diff       # rendered diff of the working copy against origin/main; pass another revision to change the base
```

`just kube test` and `just kube diff` run flate with `--path kubernetes/apps`. Pass the same path to any other flate command, for example `flate build hr radarr -n media --path kubernetes/apps`. That path leaves out `cluster-apps`, so nothing substitutes the `cluster-vars` Secret, which exists only in the cluster. In the rendered output a `${SECRET_*}` variable is therefore empty where the Kustomization has its own `postBuild.substitute`, and literal elsewhere.

Kopiur:

```bash
kubectl kopiur status -A
kubectl kopiur doctor -A
kubectl kopiur snapshot now -n <namespace> --policy <name> --wait
kubectl kopiur snapshots list -A
kubectl kopiur logs snapshot -n <namespace> <snapshot-name>
```

## GitOps Reconciliation

Flux reconciles cluster state from Git. The `flux-system` GitRepository polls `main` every minute, so a push starts reconciling within a minute. Nothing on the internet can trigger Flux: there is no webhook receiver.

To skip the wait after a push or merge, fetch `main` at once:

```bash
flux reconcile source git flux-system -n flux-system
```

The command returns once the new revision is fetched, and every Kustomization that uses the source then reconciles by itself. It only asks Flux to do sooner what it would do anyway, so it needs no approval.

`install.remediation.retries: -1` means a failing new install keeps retrying until a corrected spec is pushed.

To also force one Kustomization to re-apply, for example to retry a failed one:

```bash
flux reconcile ks <app-name> -n <namespace> --with-source
```

Flux Kustomizations live in the app's own namespace (for example `radarr` in `media`), not `flux-system`. Only `cluster-apps` and the Flux apps themselves are in `flux-system`.

## Pull Request CI Checks

CI checks are useful validation but are not a default merge gate. Do not wait for checks before merging unless the user explicitly asks.

Key checks:

- `Flate - Test` renders every Kustomization and HelmRelease with `flate test` and fails on a render error.
- `Flate - Diff` renders the diff against the pull request's base, and `Flate - Comment` posts it on the pull request.
- `Flux Local - Success` is the status the `main` ruleset requires. It passes when the test and diff jobs pass or are skipped.

Optional status check:

```bash
gh pr checks <pr-number>
```

If you choose to wait and checks fail, inspect with:

```bash
gh run view <run-id> --log-failed
```

Then fix and push again.

## Repository Settings

These live in GitHub, not in Git. Changing one is a live change that needs the operator's approval.

- Ruleset `main` requires the `Kritika / Review` and `Flux Local - Success` statuses, blocks force-pushes and deletion, and restricts updates. The repository admin role bypasses it, so only the operator can push to `main` or merge into it, and no app or workflow token can.
- Because of the update restriction, GitHub reports every pull request as blocked. Merge with `gh pr merge <number> --rebase --delete-branch --admin`, or tick the bypass box in the web UI. The bypass skips the required statuses as well, so check them yourself before merging.
- Actions may only come from GitHub or from the repository's allow-list, and must be pinned to a full commit SHA. A workflow that uses a new third-party action fails at start-up until the operator adds the action under Settings → Actions → General.
- The default workflow token is read-only. A job that writes anything must declare its own `permissions:`.
- Secret scanning and push protection are on. A push that contains a recognised credential is rejected.

## Debugging Applications

Common read-only checks:

```bash
kubectl get ks -A
kubectl get hr -A
flux get kustomization --all-namespaces
kubectl describe hr <name> -n <namespace>
kubectl logs -n <namespace> <pod>
```

Force reconciliation:

```bash
flux reconcile ks <name> -n <namespace> --with-source
```

## Suspending and Resuming Flux

Suspending a Flux Kustomization or HelmRelease is a temporary operational step that `AGENTS.md` allows without a Git commit, for example to stop Flux reverting live state during a migration or maintenance window. It is live-impacting, so confirm with the operator first. It must always be resumed: say what you suspended, and resume it before finishing so the live state matches Git again. Never use a suspend as a lasting fix or leave a resource suspended.

```bash
flux suspend ks <name> -n <namespace>
flux resume ks <name> -n <namespace>
flux suspend hr <name> -n <namespace>
flux resume hr <name> -n <namespace>
```

## Post-Merge Cleanup

After a bookmark is merged to `main`, clean up stale bookmarks and move the working copy back to main:

```bash
jj git fetch
jj bookmark delete <bookmark-name>
jj git push --deleted
jj new main
```

If multiple bookmarks were merged, delete them all before a single `jj git push --deleted`. Always leave the working copy on or above `main`, never on a stale merged revision.
