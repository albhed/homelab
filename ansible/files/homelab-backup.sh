#!/usr/bin/env bash
# Backup a freddo di Forgejo: ferma il pod, salva il volume, riavvia.
set -euo pipefail

set -a
. /etc/homelab-backup.env
set +a

ns=forgejo
pv=$(k3s kubectl get pvc -n "$ns" gitea-shared-storage -o jsonpath='{.spec.volumeName}')
dir=$(k3s kubectl get pv "$pv" -o jsonpath='{.spec.hostPath.path}{.spec.local.path}')
[ -d "$dir" ] || { echo "Volume di Forgejo non trovato: '$dir'" >&2; exit 1; }

restic cat config >/dev/null 2>&1 || restic init

trap 'k3s kubectl scale -n "$ns" deploy/forgejo --replicas=1' EXIT
k3s kubectl scale -n "$ns" deploy/forgejo --replicas=0
k3s kubectl wait -n "$ns" --for=delete pod -l app.kubernetes.io/name=forgejo --timeout=120s

cd "$dir"
restic backup . --tag forgejo
restic forget --tag forgejo --group-by host,tags --keep-daily 7 --keep-weekly 4 --prune
