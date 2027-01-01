# Platform Reference

Read this before changing Talos, storage, networking, load balancers, observability, or upgrade-related behavior.

## Repository Structure

```text
kubernetes/
├── apps/                    # Application deployments organized by namespace
├── components/              # Reusable Kustomize components
│   ├── authelia-proxy/      # Authelia ext-auth SecurityPolicy
│   ├── common/              # Namespace, GHCR pull secret, cluster vars, Helm repos
│   └── kopiur/              # Kopiur backup/credential components
└── flux/cluster/            # Top-level Flux Kustomization

talos/
├── cluster.yaml.j2          # Cluster-wide native Talos multi-doc template
├── controlplane.yaml.j2     # Control-plane-only template
├── workers.yaml.j2          # Worker-only template
├── inventory.yaml           # Node name to management IP mapping
├── secrets.yaml.j2          # 1Password-backed Talos secrets bundle for talosconfig
├── schematic.yaml.j2        # Talos Image Factory schematic
└── nodes/                   # Per-node native Talos templates

bootstrap/                   # Initial cluster bootstrap
scripts/                     # Helper scripts
.justfile                   # Root just recipes and module definitions
```

## Cluster Access

- The day-to-day kubectl context is `home-ops`. It signs in through Authelia OIDC with `kubelogin` (public client `kubernetes`, PKCE). `just kube kubeconfig` writes it, taking the cluster CA from 1Password.
- The API server trusts `https://auth.petrovic.network` through the `jwt` entry in `KubeAuthenticationConfig` (`talos/controlplane.yaml.j2`). Users map to `oidc:<username>` and LLDAP groups map to `oidc:<group>`. `kube-system/oidc-rbac` binds `oidc:admin` to `cluster-admin`.
- Tokens refresh silently for up to 12 hours of inactivity. After that, kubectl opens a browser sign-in and the command waits until it completes, including commands run by agents.
- `just kube login` signs in without a browser on the Mac, for example over SSH. It returns at once while the cached token is valid or refreshable. Otherwise it prints an Authelia device-code URL to open on any device, waits for the approval, and stores the token where the `home-ops` context reads it. The approving device must reach `auth.petrovic.network`.
- Agents run `just kube login` in the background before their first kubectl call in a session, and again if a kubectl call hangs, and relay any URL it prints. Agents cannot tell whether the operator is at the Mac.
- Break-glass access does not depend on Kubernetes or Authelia: `just talos talosconfig` renders talosconfig from 1Password, then `just talos fetch-kubeconfig` writes a cluster-admin client certificate to the gitignored repo-root `kubeconfig`. Use it with `KUBECONFIG=./kubeconfig` and delete the file afterwards. The certificate cannot be revoked and stays valid for a year.
- Bootstrap uses the same repo-root `kubeconfig`. Run `just kube kubeconfig` once Authelia is serving.

## Storage

- Rook-Ceph `ceph-block` is the default StorageClass for most RWO volumes.
- OpenEBS `openebs-hostpath` provides local high-performance volumes for workloads that need node-local scratch space.
- NFS on the UNAS Pro (`nas.petrovic.network`) is used for media storage and the Kopiur NFS repository at `/var/nfs/shared/kopiur`.
- Kopiur protects application PVCs with a dual-repository strategy:
  - NFS Kopia backups use `*-nfs` policies on an hourly hashed schedule.
  - Cloudflare R2 Kopia backups use `*-r2` policies on a weekly hashed schedule.

## Network

- Pod CIDR: `10.69.0.0/16`
- Service CIDR: `10.96.0.0/16`
- LoadBalancer VIP: `10.0.80.99`
- Routed Kubernetes LoadBalancer prefix: `10.0.88.0/24` (BGP-advertised; Envoy VIPs live here)
- Node IPs: `10.0.80.10-14` on Management VLAN 80
- Trusted VLAN 10: `10.0.10.0/24` for secondary IoT access
- CNI is Cilium, eBPF-based, without kube-proxy

## Hubble Flow Visibility

Cilium's Hubble records recent flows on each node and serves them cluster-wide through `kube-system/hubble-relay`. There is no UI. Use the `hubble` CLI from `.mise.toml` through a port-forward:

```bash
kubectl -n kube-system port-forward svc/hubble-relay 4245:80 &
hubble observe --verdict DROPPED --last 50
hubble observe --from-label app.kubernetes.io/name=<app> --last 200
hubble observe --verdict DROPPED --from-label policy.petrovic.network/public-app=true --follow
```

Each node keeps only a small ring buffer of recent flows, so check soon after reproducing a problem. For long-term trends, Prometheus scrapes the `hubble_drop_total` and `hubble_policy_verdicts_total` metrics, labelled by source and destination workload and namespace.

## Querying Prometheus, Alertmanager and Loki

Their web routes sit behind Authelia, so `curl` gets a redirect, and the Alertmanager image has no `wget` for `kubectl exec`. Query them read-only through the API server's service proxy instead. URL-encode each query.

```bash
P=/api/v1/namespaces/observability/services
kubectl get --raw "$P/kube-prometheus-stack-prometheus:9090/proxy/api/v1/query?query=<promql>"
kubectl get --raw "$P/kube-prometheus-stack-alertmanager:9093/proxy/api/v2/alerts?active=true&silenced=false&inhibited=false"
kubectl get --raw "$P/loki:3100/proxy/loki/api/v1/query?query=<logql>"
```

- Prometheus keeps 14 days or 18GB, and the size cap trims first. Check `prometheus_tsdb_lowest_timestamp_seconds` before promising a window.
- Container working set includes page cache. Compare `container_memory_rss` before calling a workload close to its memory limit.
- Loki streams carry `namespace`, `app`, `pod` and `source` labels, for example `{namespace="media", app="sonarr"}`.

## Post-Upgrade LoadBalancer/BGP Sanity Check

After any Talos or Kubernetes rollout, especially Tuppr upgrades, explicitly check north/south LoadBalancer services using `externalTrafficPolicy: Local`. `just talos upgrade-check` covers the in-cluster side (ready endpoints and unsilenced `LoadBalancerProbeFailed` alerts); the UCG next-hop check below is still manual. The upgrade process itself is described in `docs/UPGRADE.md`.

For BGP-advertised services such as `network/envoy-internal` (`10.0.88.200`) and `network/envoy-external` (`10.0.88.201`), ensure UCG BGP next-hops only include nodes with ready local endpoints. A stale next-hop can cause `connection refused` even when pods, Services, HTTPRoutes, and Envoy look healthy.

The UCG side of the BGP peering (FRR config: local AS `64513`, cluster AS `64514`, one neighbor per node) is kept for reference in `docs/ucg-cilium-bgp.conf`. It is applied on the gateway by hand, not by Flux; update it when nodes are added or replaced.

Read-only checks:

```bash
kubectl get svc -A --field-selector spec.type=LoadBalancer
kubectl get endpointslice -n <namespace> -l kubernetes.io/service-name=<service> -o wide
kubectl get pods -n <namespace> -o wide
```

## Talos Node Logging

Talos service and kernel logs flow to Loki through Vector:

```text
Talos machine.logging / KmsgLogConfig
  -> tcp://127.0.0.1:6050/ on each node
  -> hostNetwork vector-agent socket source
  -> vector-aggregator-talos.observability.svc.cluster.local:6030
  -> Loki {source="talos"}
```

Key files:

- `talos/cluster.yaml.j2`
- `kubernetes/apps/observability/vector/app/agent/resources/vector.yaml`
- `kubernetes/apps/observability/vector/app/aggregator/resources/vector.yaml`
- `kubernetes/apps/observability/loki/app/helmrelease.yaml`
- `kubernetes/apps/observability/vector/app/aggregator/talos-logs-dashboard.json`
- `kubernetes/apps/observability/vector/app/aggregator/lokirule.yaml`

Operational notes:

- `vector-agent` uses `hostNetwork: true` and listens only on host loopback `127.0.0.1:6050` for Talos TCP JSON-lines logs.
- Keep Talos log labels low-cardinality: `source`, `cluster`, `node`, `stream`, `service`, `level`.
- Do not add labels for message text, sequence numbers, kernel clock, or raw source address.
- Debug-level Talos logs are filtered before reaching Loki unless explicitly troubleshooting.
- The per-node Talos Vector throttle is intentionally conservative at 500 events/sec/node.
- Logs emitted before host-network `vector-agent` is listening can be dropped; this is accepted.
- Render with `just talos render-config <node>` and validate with `just talos validate-all`; never commit rendered Talos machine configs or Talos client configs.

Useful LogQL:

```logql
{source="talos", node="k8s-node-1"}
{source="talos", stream="service", service="kubelet"}
{source="talos", stream="kernel", level=~"warn|err|error|crit|alert|emerg"}
sum by (node, stream) (count_over_time({source="talos"}[5m]))
```
