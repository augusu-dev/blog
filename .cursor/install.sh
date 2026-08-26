#!/usr/bin/env bash
# Idempotent repository bootstrap for the blog-next dev environment.
# Installs PostgreSQL (system dep), Node dependencies, creates the local
# database, writes a local .env if missing, and syncs the Prisma schema.
set -euo pipefail
cd "$(dirname "$0")/.."

# --- PostgreSQL (system dependency) ---
if ! command -v pg_ctlcluster >/dev/null 2>&1; then
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq postgresql postgresql-contrib
fi

PG_VER="$(ls /etc/postgresql 2>/dev/null | sort -n | tail -1)"
sudo pg_ctlcluster "$PG_VER" main start 2>/dev/null || true

# Wait for the server to accept connections.
for _ in $(seq 1 30); do
  if sudo -u postgres pg_isready -q; then break; fi
  sleep 1
done

# Ensure a known password and the application database exist.
sudo -u postgres psql -c "ALTER USER postgres PASSWORD 'postgres';" >/dev/null
if ! sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname='blog'" | grep -q 1; then
  sudo -u postgres psql -c "CREATE DATABASE blog;" >/dev/null
fi

# --- Node dependencies ---
npm install

# --- Local environment variables ---
if [ ! -f .env ]; then
  cat > .env <<'EOF'
DATABASE_URL="postgresql://postgres:postgres@localhost:5432/blog?schema=public"
AUTH_SECRET="dev-local-secret-do-not-use-in-production-0123456789abcdef"
AUTH_TRUST_HOST="true"
NEXT_PUBLIC_SITE_URL="http://localhost:3000"
EOF
fi

# --- Sync Prisma schema to the database ---
npx prisma db push
