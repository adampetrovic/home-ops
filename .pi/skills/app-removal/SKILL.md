---
name: app-removal
description: Remove an app from the home-ops cluster completely, covering its Kopiur backups, Postgres role and database, references outside its directory, DNS, secrets and router forwards. Use when asked to delete, drop, remove or decommission an app.
---

# Removing an app

Pruning deletes what the app's Flux Kustomization owns, including its PVC. Everything else stays until you remove it.

## References outside the app's directory

Search with `grep -rnI -i '<app>' --exclude-dir=.git --exclude-dir=.jj --exclude-dir=.memory --exclude-dir=.pytest_cache .`. These are the usual ones:

- the namespace `kustomization.yaml` entry
- the Authelia OIDC client in `kubernetes/apps/security/authelia/app/config/configuration.yml` and its secrets in `externalsecret.yaml`, plus the namespace in `referencegrant.yaml` if no protected app is left there
- rules for the app in other apps' `app/networkpolicy.yaml`
- Gatus checks, dashboards and alert rules
- `.renovate/` rules and `README.md`

## Order matters

- **Backups go before the Git removal.** If the operator wants them deleted, delete the app's `<app>-nfs` and `<app>-r2` Snapshot CRs while the policy and credentials still exist. Select them by `spec.policyRef.name`, not by name prefix, because apps share namespaces. Push the removal only once they are gone.
- **More than 10 pending deletions on one ClusterRepository are held** by Kopiur's mass-deletion breaker. Never apply its approval annotation yourself. Confirm every Snapshot with a `deletionTimestamp` cluster-wide belongs to this app, then give the operator the command from the Snapshot's condition message to run with `!`.
- **The database goes in two pushes**, as "Removing an App's Database" in `docs/agent/app-deployments.md` describes.
- **`${SECRET_*}` fields leave the `cluster-secrets` 1Password item only after the push has reconciled.** Removing one earlier breaks the shared secret for every app.

## Operator steps

List these for the operator after the push: the 1Password fields and the app's own item, router port forwards and DNS records that Git does not manage, and automations in `~/code/hass-config` that use the app.
