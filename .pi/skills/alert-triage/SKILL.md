---
name: alert-triage
description: Triage a firing or resolved Prometheus alert from the home-ops cluster, such as one pasted from the Telegram alert bot. Use when the user pastes an alert, says alerts are firing, or asks why an alert fired.
---

# Alert triage

1. Read the alert's rule in Git: `grep -rn -A12 'alert: <Name>' kubernetes`. Its `expr`, `for` and description say what tripped it.
2. Get the live labels and start time from Alertmanager, and the metric from Prometheus, as "Querying Prometheus, Alertmanager and Loki" in `docs/agent/platform.md` shows. A resolved alert may need only an explanation.
3. If a service is down, follow the outage rule in `AGENTS.md`: restore first, diagnose after.
4. A fix lands in Git. A silence is a `Silence` in `kubernetes/apps/observability/silence-operator/silences/silences.yaml`, named for what it hides and linked to the issue that explains it.

## Alerts with a known fix

- `NFSStaleFileHandles`: pods hold NFS handles that went stale on the UNAS. Find the pod with Loki: `sum by (namespace, app) (count_over_time({source="kubernetes"} |~ "(?i)stale file handle" [24h]))`. If `talosctl -n <ip> ls <mountpoint>` is clean on each node, only that app is affected. Delete that pod, with approval. A NAS settings or firmware change that restarts its NFS server stales every mount, so then recreate each pod with an NFS volume, one at a time. Never `rollout restart`.
- `KubeJobFailed` on a Kopiur mover Job (`<app>-nfs-<timestamp>` or `<app>-r2-<timestamp>`): read `kubectl kopiur logs snapshot` through the `kopiur` skill. File ownership in the source PVC that does not match `KOPIUR_PUID`/`KOPIUR_PGID` is a common cause. The alert clears once the failed Job is deleted, so delete it only after the cause is fixed and a snapshot succeeds.
- `HelmReleaseReconciliationFailure` or `KustomizationReconciliationFailure` right after a merge: read the object's `Ready` message. Fix forward in Git; do not roll back by hand.
