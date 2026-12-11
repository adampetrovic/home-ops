# system-upgrade

Automated Talos Linux and Kubernetes upgrades via [tuppr](https://github.com/home-operations/tuppr).

## How It Works

tuppr is a Kubernetes controller that watches two custom resources — `TalosUpgrade` and `KubernetesUpgrade` — and performs rolling upgrades when the target version changes.

### Upgrade Flow

1. **Renovate** detects a new Talos or Kubernetes version and opens a PR bumping the version in `talosupgrade.yaml` or `kubernetesupgrade.yaml`
2. **PR is merged** → Flux picks up the commit within a minute and reconciles the new version into the cluster
3. **tuppr detects version drift** between the CR and the running cluster
4. **Health checks run** — Kopiur must not have in-progress backup/restore/maintenance work, every CNPG cluster must be fully ready, and Ceph must not be `HEALTH_ERR` or report a blocking health code. The full gate and hook behaviour is in `docs/UPGRADE.md`
5. **Talos upgrades** proceed node-by-node: drain → upgrade → reboot → verify → uncordon → health check → next node
6. **Kubernetes upgrades** run as a single operation against a control plane node via the Talos API

Talos and Kubernetes upgrades are **mutually exclusive** — if both CRs have pending upgrades, one waits for the other to complete.

### Health Checks

Before each node upgrade (Talos) or before starting (Kubernetes), tuppr evaluates:

| Check | Expression | Purpose |
|-------|-----------|---------|
| Kopiur | `Snapshot`, replication, active `Restore`, and manual `Maintenance` phases are not in-progress | Don't upgrade while backup/restore work is running; passive restore populators may remain `Pending` while awaiting a new PVC |
| CloudNativePG | `Cluster` `readyInstances` equals `spec.instances` | Don't upgrade while a Postgres cluster is missing an instance |
| Rook-Ceph | `CephCluster` health is not `HEALTH_ERR` and reports none of the blocking codes (`MON_DOWN`, `OSD_DOWN`, `PG_DEGRADED`, …) | Don't upgrade while Ceph is degraded |

After a Talos node reboots, Ceph OSDs restart and report `OSD_DOWN` and `PG_DEGRADED` until they rejoin. tuppr waits for those to clear before proceeding to the next node.

### Upgrade Order for Minor Versions

When upgrading both Talos and Kubernetes minor versions, **order matters**:

1. **Upgrade Talos first** — each Talos version has a maximum supported Kubernetes version
2. **Then upgrade Kubernetes** — only after all nodes are on the new Talos version

For example, Talos v1.11.x supports Kubernetes up to v1.34.x. To get to Kubernetes v1.35.x, you must first upgrade Talos to v1.12.x.

## Architecture

```
kubernetes/apps/system-upgrade/
├── kustomization.yaml                    # Namespace entry point
└── tuppr/
    ├── ks.yaml                           # Flux Kustomizations (controller + upgrades)
    ├── app/
    │   ├── kustomization.yaml
    │   ├── helmrelease.yaml              # tuppr controller (2 replicas, HA)
    │   └── ocirepository.yaml            # OCI chart source
    └── upgrades/
        ├── kustomization.yaml
        ├── rbac.yaml                     # Hook RBAC to suspend and resume Kopiur backups
        ├── talosupgrade.yaml             # TalosUpgrade CR — target Talos version
        └── kubernetesupgrade.yaml        # KubernetesUpgrade CR — target K8s version
```

Flux deploys in two phases via `ks.yaml`:
- **tuppr** — the controller and CRDs (`wait: true`)
- **tuppr-upgrades** — the upgrade CRs (`dependsOn: tuppr`)

### Prerequisites

Talos API access for the `system-upgrade` namespace is configured in `talos/controlplane.yaml.j2`:

```yaml
apiVersion: v1alpha1
kind: KubeTalosAPIAccessConfig
allowedRoles:
  - os:admin
allowedKubernetesNamespaces:
  - system-upgrade
```

## Monitoring a Rollout

### Quick status

```bash
kubectl get talosupgrade,kubernetesupgrade -n system-upgrade
```

Output shows the phase (`Pending`, `HealthChecking`, `PreHook`, `Draining`, `Upgrading`, `Rebooting`, `PostHook`, `Completed`, `Failed` or `MaintenanceWindow`) and the current node.

### Watch the upgrade

```bash
# Pane 1: upgrade progress
kubectl get talosupgrade,kubernetesupgrade -n system-upgrade -w

# Pane 2: controller logs
kubectl logs -n system-upgrade deployment/tuppr -f

# Pane 3: node health
kubectl get nodes -w
```

### Check health gates

If an upgrade is stuck in `Pending` between nodes:

```bash
# Is Ceph healthy?
kubectl get cephcluster -n rook-ceph -o jsonpath='{.items[0].status.ceph.health}'

# Is Kopiur running backup/restore work?
kubectl get snapshots,snapshotreplications,repositoryreplications -A \
  -o custom-columns=KIND:.kind,NAMESPACE:.metadata.namespace,NAME:.metadata.name,PHASE:.status.phase \
  | awk 'NR == 1 || $4 ~ /^(Pending|Running|Replicating|Deleting)$/'; \
kubectl get restores -A \
  -o custom-columns=KIND:.kind,NAMESPACE:.metadata.namespace,NAME:.metadata.name,PHASE:.status.phase \
  | awk 'NR == 1 || $4 ~ /^(Resolving|Restoring)$/'
```

### Watch upgrade jobs

tuppr creates a Job per node (Talos) or a single Job (Kubernetes):

```bash
kubectl get jobs -n system-upgrade -w
kubectl logs -n system-upgrade -l app.kubernetes.io/name=talos-upgrade -f
```

### Prometheus metrics

```bash
kubectl port-forward -n system-upgrade deployment/tuppr 8081:8081
curl -s http://localhost:8081/metrics | grep tuppr_
```

Key metrics:
- `tuppr_talos_upgrade_phase`
- `tuppr_talos_upgrade_nodes` / `tuppr_talos_upgrade_nodes_completed`
- `tuppr_upgrade_job_duration_seconds`

## Troubleshooting

### Reset a failed upgrade

```bash
kubectl annotate talosupgrade talos -n system-upgrade tuppr.home-operations.com/reset="$(date)"
kubectl annotate kubernetesupgrade kubernetes -n system-upgrade tuppr.home-operations.com/reset="$(date)"
```

### Suspend upgrades

```bash
# Prevent tuppr from acting (e.g. for manual maintenance)
kubectl annotate talosupgrade talos -n system-upgrade tuppr.home-operations.com/suspend="true"
kubectl annotate kubernetesupgrade kubernetes -n system-upgrade tuppr.home-operations.com/suspend="true"

# Resume
kubectl annotate talosupgrade talos -n system-upgrade tuppr.home-operations.com/suspend-
kubectl annotate kubernetesupgrade kubernetes -n system-upgrade tuppr.home-operations.com/suspend-
```

### Emergency stop

```bash
kubectl scale deployment tuppr --replicas=0 -n system-upgrade
```

### Detailed status

```bash
kubectl describe talosupgrade talos -n system-upgrade
kubectl describe kubernetesupgrade kubernetes -n system-upgrade
```
