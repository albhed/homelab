#!/usr/bin/env bash
# Uso: sudo homelab-restore [ID_SNAPSHOT]   (default: l'ultimo)
# ATTENZIONE: sostituisce i dati di Forgejo con quelli dello snapshot.
set -euo pipefail

set -a
. /etc/homelab-backup.env
set +a

snapshot=${1:-latest}
ns=forgejo
pv=$(k3s kubectl get pvc -n "$ns" gitea-shared-storage -o jsonpath='{.spec.volumeName}')
dir=$(k3s kubectl get pv "$pv" -o jsonpath='{.spec.hostPath.path}{.spec.local.path}')
[ -d "$dir" ] || { echo "Volume di Forgejo non trovato: '$dir'" >&2; exit 1; }

# controlla che il repository sia leggibile prima di toccare qualcosa
restic snapshots --tag forgejo

k3s kubectl scale -n "$ns" deploy/forgejo --replicas=0
k3s kubectl wait -n "$ns" --for=delete pod -l app.kubernetes.io/name=forgejo --timeout=120s

old="$dir.old-$(date +%Y%m%d-%H%M%S)"
cp -a "$dir" "$old"
find "$dir" -mindepth 1 -delete

# se il restore fallisce lo script si ferma qui: Forgejo resta spento e la copia resta in $old
restic restore "$snapshot" --tag forgejo --target "$dir"

k3s kubectl scale -n "$ns" deploy/forgejo --replicas=1
echo "Ripristino completato. Se tutto funziona, elimina la copia: sudo rm -rf '$old'"
