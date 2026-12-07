<div align="center">

<img src="https://raw.githubusercontent.com/adampetrovic/home-ops/main/docs/assets/logo.png" align="center" width="144px" height="144px"/>

# Home Operations Repository

_A comprehensive Kubernetes-native home infrastructure platform_

**🚀 GitOps • 🔒 Security-First • 🤖 Fully Automated**

![License](https://img.shields.io/github/license/adampetrovic/home-ops?color=blue&style=flat-square)
![GitHub last commit](https://img.shields.io/github/last-commit/adampetrovic/home-ops?style=flat-square)
![Kubernetes](https://img.shields.io/badge/k8s-v1.37.2-blue?style=flat-square)
![Talos](https://img.shields.io/badge/talos-v1.14.5-orange?style=flat-square)

</div>

---

## 📖 Overview

This repository contains the complete infrastructure-as-code (IaC) configuration for my home operations platform. Built on modern cloud-native principles, it demonstrates enterprise-grade practices scaled down for home use, featuring:

- **🏗️ Kubernetes-Native Architecture**: Built on [Talos Linux](https://talos.dev) for immutable infrastructure
- **⚡ GitOps Workflow**: Managed by [Flux CD](https://fluxcd.io) for declarative, Git-driven deployments
- **🔐 Zero-Trust Security**: Comprehensive authentication, authorization, and secrets management
- **🤖 Full Automation**: From hardware provisioning to application deployment
- **📊 Complete Observability**: Metrics, logs, traces, and alerting across the stack
- **🏠 Smart Home Integration**: IoT, automation, and media management platform

### 🎯 Core Principles

- **Infrastructure as Code**: Everything defined declaratively in Git
- **GitOps**: Git as the single source of truth for cluster state
- **Security by Design**: Zero-trust networking, encrypted secrets, automated updates
- **Cloud-Native**: Kubernetes-first, microservices architecture
- **Observability**: Comprehensive monitoring and alerting
- **Automation**: Minimal manual intervention required

---

## 🏗️ Infrastructure

### Cluster Architecture

The platform runs on a **high-availability Kubernetes cluster** powered by Talos Linux:

| Component | Details |
|-----------|---------|
| **OS** | [Talos Linux](https://talos.dev) v1.14.5 - Immutable, API-driven Linux |
| **Kubernetes** | v1.37.2 - Latest stable Kubernetes |
| **CNI** | [Cilium](https://cilium.io) - eBPF-based networking and security |
| **Ingress** | [Envoy Gateway](https://gateway.envoyproxy.io) - Gateway API-based ingress |
| **Nodes** | 3x Control Plane + 2x Workers |
| **High Availability** | Virtual IP, distributed etcd, automated failover |

### 🖥️ Hardware Specifications

| Device | Count | CPU | Cores | RAM | OS | Data | Purpose |
|--------|-------|-----|-------|-----|---------|-----------|---------|
| **Intel NUC12WSHi7** | 2 | i7-1260P | 12 (16 threads) | 64GB | 1TB SSD | 1TB NVMe | Kubernetes Control Plane |
| **Intel NUC11PAHi7** | 1 | i7-1165G7 | 4 (8 threads) | 64GB | 1TB SSD | 1TB NVMe | Kubernetes Control Plane |
| **Intel NUC11PAHi7** | 1 | i7-1165G7 | 4 (8 threads) | 64GB | 1TB SSD | 1TB NVMe | Kubernetes Worker Node |
| **Minisforum MS-01** | 1 | i9-13900H | 14 (20 threads) | 96GB | 1TB NVMe | 2TB NVMe | Kubernetes Worker Node |
| **UniFi UNAS Pro 8** | 1 | - | - | - | - | 6×16TB | NAS Storage |
| **Synology DVA1622** | 1 | Atom C3508 | - | 4GB | - | 2×4TB | NVR/Security Cameras |
| **UniFi Cloud Gateway** | 1 | - | - | - | - | - | Gateway/Router |
| **UniFi US-48-500W** | 1 | - | - | - | - | - | 48-Port PoE Switch |
| **APC SMC1000I-2UC** | 1 | - | - | - | - | - | UPS Power Management |

### 🌐 Network Topology

- **Management VLAN** (VLAN 80): `10.0.80.0/21` - Kubernetes nodes
- **Trusted VLAN** (VLAN 10): `10.0.10.0/24` - Home devices, secondary k8s interfaces
- **Cluster Networking**:
  - Pod CIDR: `10.69.0.0/16`
  - Service CIDR: `10.96.0.0/16`
  - LoadBalancer VIP: `10.0.80.99`
  - Routed LoadBalancer prefix: `10.0.88.0/24`

---

## 🚀 Applications

The platform hosts **70+ applications** across multiple categories:

### 🏠 Home Automation
- **[Home Assistant](https://home-assistant.io)** - Comprehensive home automation platform
- **[ESPHome](https://esphome.io)** - ESP8266/ESP32 device management
- **[Zigbee2MQTT](https://zigbee2mqtt.io)** - Zigbee device bridge
- **[Mosquitto](https://mosquitto.org)** - MQTT message broker
- **[Frigate](https://frigate.video)** - AI-powered network video recorder
- **[go2rtc](https://github.com/AlexxIT/go2rtc)** - Real-time streaming server
- **[TeslaMate](https://github.com/teslamate-org/teslamate)** - Tesla vehicle data logging and analytics
- **[sigenergy2mqtt](https://github.com/seud0nym/sigenergy2mqtt)** - Sigenergy solar and battery data bridged to MQTT
- **[Fernwood Booker](https://github.com/adampetrovic/fernwood-booker)** - Custom multi-tenant appointment booking system
- **[Change Detection](https://changedetection.io)** - Website monitoring

### 📺 Media Management
- **[Plex](https://plex.tv)** - Media server and streaming platform
- **[Immich](https://immich.app)** - Photo and video library
- **[Sonarr](https://sonarr.tv)** - TV series management
- **[Radarr](https://radarr.video)** - Movie management
- **[Lidarr](https://lidarr.audio)** - Music management
- **[Prowlarr](https://prowlarr.com)** - Indexer aggregator
- **[Bazarr](https://bazarr.media)** - Subtitle management
- **[SABnzbd](https://sabnzbd.org)** - Usenet downloader
- **[qBittorrent](https://qbittorrent.org)** - BitTorrent client
- **[Jellyseerr](https://jellyseerr.dev)** - Media request management
- **[Tautulli](https://tautulli.com)** - Plex analytics and monitoring
- **[Tracearr](https://github.com/connorgallopo/tracearr)** - Plex stream tracking and account-sharing detection
- **[Maintainerr](https://github.com/maintainerr/maintainerr)** - Rule-based cleanup of unwatched Plex media
- **[Cleanrr](https://github.com/zariel/cleanrr)** - Radarr and Sonarr library cleanup
- **[Profilarr](https://github.com/Dictionarry-Hub/profilarr)** - Quality profile and custom format sync for Radarr and Sonarr
- **[Unpackerr](https://unpackerr.zip)** - Archive extraction automation
- **[Shelfmark](https://github.com/calibrain/shelfmark)** - Calibre-based book management
- **[BookOrbit](https://github.com/bookorbit/bookorbit)** - Self-hosted book library
- **[Qui](https://github.com/autobrr/qui)** - Autobrr web UI
- **[Plexovic Gatus](https://github.com/TwiN/gatus)** - Media service monitoring and status page

### 🛠️ Productivity & Tools
- **[Atuin](https://atuin.sh)** - Shell history sync and search
- **[Memos](https://usememos.com)** - Privacy-first note-taking
- **[Miniflux](https://miniflux.app)** - Minimalist RSS reader
- **[Paperless-NGX](https://paperless-ngx.readthedocs.io)** - Document management system
- **[Baby Buddy](https://github.com/babybuddy/babybuddy)** - Baby care tracking
- **[Actual Budget](https://actualbudget.org)** - Local-first personal budgeting
- **[Homebox](https://github.com/sysadminsmedia/homebox)** - Home inventory management
- **[Readeck](https://readeck.org)** - Read-it-later and bookmark archive
- **[Hister](https://github.com/asciimoo/hister)** - Searchable index of browsing history

### 🗄️ Database & Storage
- **[CloudNative-PG](https://cloudnative-pg.io)** - PostgreSQL operator
- **[PgAdmin](https://pgadmin.org)** - PostgreSQL administration
- **[Dragonfly](https://www.dragonflydb.io/)** - In-memory data store, drop-in Redis replacement
- **[Garage](https://garagehq.deuxfleurs.fr)** - Distributed S3-compatible object storage

### 🔐 Security & Authentication
- **[Authelia](https://authelia.com)** - Authentication and authorization server
- **[LLDAP](https://github.com/lldap/lldap)** - Lightweight LDAP implementation
- **[Vaultwarden](https://github.com/dani-garcia/vaultwarden)** - Bitwarden-compatible password manager
- **[External Secrets](https://external-secrets.io)** - Secrets management with 1Password
- **[cert-manager](https://cert-manager.io)** - Automatic TLS certificate management

### 🌐 Networking & DNS
- **[Cilium](https://cilium.io)** - eBPF-based CNI and security
- **[Envoy Gateway](https://gateway.envoyproxy.io)** - Gateway API-based ingress (Internal + External gateways)
- **[Cloudflared](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/)** - Secure tunnels to Cloudflare
- **[External DNS](https://kubernetes-sigs.github.io/external-dns/)** - Automatic DNS record management (Cloudflare for external, UniFi for internal)
- **[CoreDNS](https://coredns.io)** - Cluster DNS with conditional forwarding for internal domains
- **[Blocky](https://0xerr0r.github.io/blocky/)** - Network-wide ad blocking
- **[Multus](https://github.com/k8snetworkplumbingwg/multus-cni)** - Multiple network interfaces
- **NTPd** - Network time protocol server
- **SMTP Relay** - Outbound email service
- **[UniFi OS Backup](https://github.com/mafredri/unifi-os-backup)** - Scheduled backups of UniFi OS consoles

### 📊 Observability & Monitoring
- **[Prometheus](https://prometheus.io)** - Metrics collection and alerting
- **[Grafana](https://grafana.com)** - Metrics visualization and dashboards
- **[Loki](https://grafana.com/oss/loki/)** - Log aggregation and analysis
- **[Vector](https://vector.dev)** - Log collection and routing
- **[InfluxDB](https://influxdata.com)** - Time-series database
- **[UnPoller](https://github.com/unpoller/unpoller)** - UniFi metrics collection
- **[Gatus](https://github.com/TwiN/gatus)** - Service health checks and status page
- **[Kubetail](https://github.com/kubetail-org/kubetail)** - Real-time Kubernetes log viewer
- **[Blackbox Exporter](https://github.com/prometheus/blackbox_exporter)** - Endpoint probing over HTTP, TCP and ICMP
- **[smartctl Exporter](https://github.com/prometheus-community/smartctl_exporter)** - Disk SMART health metrics
- **[Silence Operator](https://github.com/giantswarm/silence-operator)** - Alertmanager silence management

### 💾 Storage Management
- **[Rook-Ceph](https://rook.io)** - Distributed block and object storage
- **[OpenEBS](https://openebs.io)** - Local persistent volumes
- **[Kopiur](https://github.com/home-operations/kopiur)** - PVC backup and restore
- **Snapshot Controller** - Volume snapshot management

### ⚙️ System Services
- **[Reloader](https://github.com/stakater/Reloader)** - Automatic pod restarts on config changes
- **[Descheduler](https://github.com/kubernetes-sigs/descheduler)** - Pod rescheduling optimization
- **[Spegel](https://github.com/spegel-org/spegel)** - Local container registry mirror
- **[Intel Device Plugin](https://github.com/intel/intel-device-plugins-for-kubernetes)** - GPU and hardware acceleration
- **[Node Feature Discovery](https://kubernetes-sigs.github.io/node-feature-discovery/)** - Hardware feature detection
- **[Metrics Server](https://github.com/kubernetes-sigs/metrics-server)** - Resource usage metrics
- **[Tuppr](https://github.com/home-operations/tuppr)** - Automated Talos Linux and Kubernetes upgrades

---

## 🏛️ Architecture

### GitOps Workflow

```mermaid
graph TD
    A[Developer] -->|Git Push| B[GitHub Repository]
    B -->|Webhook| C[Flux CD]
    C -->|Pull Changes| B
    C -->|Apply Manifests| D[Kubernetes Cluster]
    D -->|Sync Status| C
    E[Renovate Bot] -->|Dependency Updates| B
    F[External Secrets] -->|Fetch Secrets| G[1Password]
    F -->|Create K8s Secrets| D
```

**[Flux CD](https://fluxcd.io)** continuously monitors the Git repository and automatically applies changes to the cluster:

1. **Source Controller** - Monitors Git repositories and Helm charts
2. **Kustomize Controller** - Applies Kustomize configurations
3. **Helm Controller** - Manages Helm releases
4. **Notification Controller** - Receives the GitHub webhook and dispatches events

### Security Architecture

```mermaid
graph TD
    A[Internet] -->|HTTPS| B[Cloudflare]
    B -->|Cloudflare Tunnel| C[Envoy Gateway]
    A -->|HTTPS| C
    C -->|Ext Auth| D[Authelia]
    D -->|LDAP Auth| E[LLDAP]
    D -->|Authorized| F[Application]
    G[External Secrets] -->|API| H[1Password Connect]
    G -->|K8s Secrets| F
```

- **Zero-Trust Network**: All traffic encrypted and authenticated
- **Multi-Factor Authentication**: TOTP and WebAuthn/passkeys
- **Secrets Management**: Stored in 1Password and synced with External Secrets
- **Certificate Management**: Automated TLS with Let's Encrypt
- **Network Policies**: Microsegmentation with Cilium

### Storage Strategy

```mermaid
graph TD
    A[Applications] -->|RWO Volumes| B[Rook-Ceph RBD]
    A -->|RWX Volumes| C[Rook-Ceph FS]
    A -->|Local Volumes| D[OpenEBS LocalPV]
    B -->|Snapshot Backup| E[Kopiur]
    C -->|Snapshot Backup| E
    E -->|Kopia| F[NFS Repository]
    E -->|Kopia| G[Cloudflare R2]
    H[NAS] -->|NFS| A
```

- **Distributed Storage**: Rook-Ceph across all nodes for redundancy
- **Local Storage**: OpenEBS for high-performance local volumes
- **Network Storage**: NFS mounts from UniFi UNAS Pro 8
- **Backup Strategy**: Kopiur dual-repository backups — hourly Kopia snapshots to NFS and weekly Kopia snapshots to Cloudflare R2 for off-site disaster recovery

### Networking Deep Dive

- **CNI**: Cilium with eBPF for high-performance networking (deployed without kube-proxy)
- **Load Balancing**: Cilium LB IPAM for bare-metal LoadBalancer services
- **Ingress**: Envoy Gateway with dual Gateways (internal + external) using the Kubernetes Gateway API
- **DNS**: Blocky for network-wide filtering, UniFi for internal DNS records, Cloudflare for external DNS, CoreDNS with conditional forwarding for in-cluster resolution
- **Multi-Homing**: Multus CNI for additional network interfaces (IoT VLAN access)
- **Tunnel**: Cloudflared for secure external access through Cloudflare

### Internal DNS with Blocky

Blocky answers plain DNS and DNS-over-TLS directly on the VIP. DNS-over-HTTPS on
port 443 goes through `envoy-internal`, which forwards only `/dns-query`.
Blocky's API and web UI are at `blocky.petrovic.network` behind Authelia.

```mermaid
flowchart LR
    C["UniFi client"] --> U["UniFi LAN / VLAN"]
    U --> VIP["10.0.88.53\ndns.petrovic.network"]
    VIP -->|"53, 853"| S["network/blocky-dns\nLoadBalancer Service"]
    VIP -->|"443"| E["network/blocky-doh\nenvoy-internal, /dns-query only"]
    S --> B["blocky\n2 replicas"]
    E --> B
    B --> R["Cloudflare and Google\nDoH / DoT"]
    B -->|"petrovic.network"| GW
    T["Talos nodes\nno Blocky dependency"] -.-> GW["UniFi gateway\n10.0.0.1"]
    T -.-> CF["Cloudflare DNS\n1.1.1.1"]
```

---

## 🔧 Operations & Automation

### Just Automation

The repository includes a focused set of [just](https://just.systems) recipes for operations we actually run:

```bash
# Cluster operations
just talos render-config k8s-node-1      # Render native Talos config to stdout
just talos validate-all                  # Validate all rendered Talos configs
just talos dry-run-all                   # Dry-run apply all node configs
just talos apply-node k8s-node-1         # Apply a reviewed config change
just talos fetch-kubeconfig              # Generate kubeconfig
just talos upgrade k8s-node-4            # Break-glass Talos OS upgrade on one node
just talos nuke destroy-cluster          # Reset nodes to maintenance mode (DESTRUCTIVE!)

# Bootstrap / disaster recovery
op run -- just bootstrap preflight      # Check tools, credentials, rendering, and node reachability
op run -- just bootstrap verify         # Verify the core bootstrap substrate
op run -- just bootstrap verify-full    # Verify full GitOps/storage/app convergence

# Volume backup operations
kubectl kopiur status -A                                      # Repository, policy, and in-flight backup status
kubectl kopiur snapshots list -A                              # List Kopiur snapshot CRs
kubectl kopiur snapshot now -n <ns> --policy <policy> --wait  # Trigger and wait for a backup
kubectl kopiur logs snapshot -n <ns> <snapshot>               # Stream mover logs for a backup

# Kubernetes operations
just kube delete-failed-pods       # Delete pods with failed status
```

### Upgrade Procedures

- **Talos OS**: Automated rolling upgrades via [Tuppr](https://github.com/home-operations/tuppr) or manual via `just talos upgrade <node-name>`
- **Kubernetes**: Automated via Tuppr or manual coordinated upgrades following compatibility matrix
- **Applications**: Automated via Renovate bot + Flux CD
- **Full documentation**: See [docs/UPGRADE.md](docs/UPGRADE.md)

### Disaster Recovery

Complete destructive cluster rebuild capability:
1. **Preflight**: `op run -- just bootstrap preflight` checks tools, credentials, rendering, and Talos node reachability
2. **Hardware Reset**: PXE boot into Talos maintenance mode or run `just talos nuke destroy-cluster`
3. **Cluster Bootstrap**: `op run -- just bootstrap cluster` recreates Talos/Kubernetes and installs Flux
4. **Backup Restoration**: Kopiur restores PVCs from Kopia on NAS/NFS; R2 is the manual fallback copy
5. **Verification**: `op run -- just bootstrap verify` then `op run -- just bootstrap verify-full`
6. **Full documentation**: See [docs/BOOTSTRAP.md](docs/BOOTSTRAP.md)

---

## 📁 Repository Structure

```
📁 kubernetes/
├── 📁 apps/              # Application deployments organized by namespace
│   ├── 📁 automation/    # Home automation stack
│   ├── 📁 cert-manager/  # Certificate management
│   ├── 📁 database/      # Database services
│   ├── 📁 default/       # Default namespace apps (atuin, memos, etc.)
│   ├── 📁 external-secrets/ # Secrets management with 1Password
│   ├── 📁 flux-system/   # Flux operator and instance
│   ├── 📁 kube-system/   # Core cluster services (cilium, metrics, etc.)
│   ├── 📁 media/         # Media management applications
│   ├── 📁 network/       # Networking and DNS services
│   ├── 📁 observability/ # Monitoring and logging
│   ├── 📁 openebs-system/ # OpenEBS storage
│   ├── 📁 projects/      # Personal project deployments (private images)
│   ├── 📁 rook-ceph/     # Rook-Ceph distributed storage
│   ├── 📁 security/      # Authentication and security
│   ├── 📁 storage/       # Garage object storage
│   ├── 📁 system-upgrade/ # Automated Talos/K8s upgrades (Tuppr)
│   └── 📁 kopiur-system/ # Kopiur backup services
├── 📁 components/        # Reusable Kustomize components
│   ├── 📁 authelia-proxy/ # Authelia ext-auth security policy
│   ├── 📁 common/        # Common configurations
│   └── 📁 kopiur/        # Kopiur backup/secret components
└── 📁 flux/              # Flux system configuration
    └── 📁 cluster/       # Cluster-wide configurations

📁 talos/                 # Native Talos Linux configuration templates
├── cluster.yaml.j2       # Cluster-wide multi-document template
├── controlplane.yaml.j2  # Control-plane-only template
├── workers.yaml.j2       # Worker-only template
├── inventory.yaml        # Node name to management IP mapping
├── secrets.yaml.j2       # 1Password-backed Talos secrets bundle for talosconfig
├── schematic.yaml.j2     # Talos Image Factory schematic
└── 📁 nodes/             # Per-node configuration templates
    ├── 📁 controlplane/  # Control-plane nodes
    └── 📁 workers/      # Worker nodes

📁 bootstrap/             # Initial cluster bootstrapping
├── crds/                 # Standalone bootstrap CRD inventory
├── helmfile/             # Split Helmfile state for bootstrap apps and chart-owned CRDs
└── kustomize/            # Bootstrap namespaces and seed resources

📁 scripts/               # Helper scripts
└── 📁 lib/               # Script libraries

📁 docs/                  # Documentation
├── BOOTSTRAP.md          # Bootstrap procedures
├── NODE-REPLACEMENT.md   # Node replacement guide
├── POWER-SHUTDOWN.md     # Planned power shutdown and recovery
├── UPGRADE.md            # Upgrade procedures
├── ucg-cilium-bgp.conf   # UCG-side BGP peering reference (applied by hand)
└── 📁 agent/             # AI agent procedures (read gates from AGENTS.md)

.justfile                 # Root just module definitions
📁 talos/scripts/        # Talos helper scripts used by just recipes
📁 kubernetes/components/kopiur/
├── 📁 backup/            # Shared SnapshotPolicy/SnapshotSchedule component
└── 📁 secret/            # Shared Kopiur repository secret component
```

### Application Organization

Each application follows a consistent structure:
```
app-name/
├── app/                     # Application manifests
│   ├── helmrelease.yaml     # Helm chart configuration
│   ├── kustomization.yaml   # Kustomize configuration
│   ├── externalsecret.yaml  # Secret management (if needed)
│   └── configs/             # Additional config files (optional)
└── ks.yaml                  # Flux Kustomization
```

---

## 🚀 Getting Started

### Prerequisites

- **Hardware**: Minimum 3x bare-metal servers or VMs with 16GB+ RAM
- **Network**: VLAN-capable switch and router/firewall
- **DNS**: Domain name with Cloudflare DNS management (external), UniFi gateway for internal DNS
- **Secrets**: 1Password account for secrets management
- **Tools**: Run `mise install` for the pinned toolchain in `.mise.toml` (`talosctl`, `minijinja-cli`, `kubectl`, `flux`, `helm`, `helmfile`, `op`, `just`, `jq`, `yq`, etc.)

### Quick Start

1. **Fork this repository** and customize for your environment
2. **Configure secrets**: Set up the `k8s` vault in 1Password and a Connect server
3. **Prepare hardware**: Boot Talos Linux maintenance mode on your nodes
4. **Run bootstrap preflight**:
   ```bash
   op run -- just bootstrap preflight
   ```
5. **Bootstrap cluster**:
   ```bash
   op run -- just bootstrap cluster
   ```
6. **Verify convergence**:
   ```bash
   just bootstrap verify
   just bootstrap verify-full
   ```

### Configuration Areas

Key files to customize for your environment:
- `talos/cluster.yaml.j2`, `talos/nodes/**`, and `talos/inventory.yaml` - Talos hardware and network configuration
- `kubernetes/components/common/vars/externalsecret.yaml` - Cluster-wide Flux substitution variables from 1Password

---

## ☁️ Cloud Dependencies

| Service | Purpose | Cost |
|---------|---------|------|
| [1Password](https://1password.com) | Secrets management via External Secrets | ~$100/year |
| [Cloudflare](https://cloudflare.com) | DNS, CDN, R2 storage, and secure tunnels | Free |
| [GitHub](https://github.com) | Source control and CI/CD | Free |
| **Total** | | **~$8/month** |

---

## 🤝 Community & Inspiration

This repository builds upon the excellent work of the [k8s-at-home](https://discord.gg/k8s-at-home) community. Special thanks to:

- **[onedr0p/cluster-template](https://github.com/onedr0p/cluster-template)** - GitOps cluster template
- **[k8s-at-home/charts](https://github.com/k8s-at-home/charts)** - Kubernetes Helm charts
- **Talos Linux Community** - Modern Kubernetes platform

---

## 📄 License

This project is licensed under the [MIT License](LICENSE) - see the LICENSE file for details.

---

<div align="center">

**⭐ If you find this repository helpful, please consider giving it a star!**

[🐛 Report Bug](https://github.com/adampetrovic/home-ops/issues) • [💡 Request Feature](https://github.com/adampetrovic/home-ops/issues) • [💬 Discussions](https://github.com/adampetrovic/home-ops/discussions)

</div>
