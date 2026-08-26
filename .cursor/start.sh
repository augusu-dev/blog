#!/usr/bin/env bash
# Per-boot startup: ensure PostgreSQL is running before the dev server starts.
set -euo pipefail

PG_VER="$(ls /etc/postgresql 2>/dev/null | sort -n | tail -1)"
sudo pg_ctlcluster "$PG_VER" main start 2>/dev/null || true

for _ in $(seq 1 30); do
  if sudo -u postgres pg_isready -q; then break; fi
  sleep 1
done
