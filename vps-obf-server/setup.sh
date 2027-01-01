#!/usr/bin/env bash
set -euo pipefail

APP_DIR="/opt/cukurukuk-obf"
PORT="${PORT:-4100}"

echo "[1/5] Installing Node.js, Lua, Git, Curl..."
apt-get update -y
apt-get install -y curl git lua5.4 nodejs

echo "[2/5] Preparing $APP_DIR & cloning Prometheus..."
mkdir -p "$APP_DIR"
if [ ! -d "$APP_DIR/Prometheus/.git" ]; then
  git clone --depth 1 https://github.com/prometheus-lua/Prometheus.git "$APP_DIR/Prometheus"
fi

echo "[3/5] Copying server.mjs..."
cp -f "$(dirname "$0")/server.mjs" "$APP_DIR/server.mjs"

echo "[4/5] Generating .env (keeps existing OBF_API_KEY if present)..."
if [ ! -f "$APP_DIR/.env" ]; then
  GEN_KEY="ck_obf_$(openssl rand -hex 24)"
  cat << EOF > "$APP_DIR/.env"
PORT=${PORT}
HOST=0.0.0.0
OBF_API_KEY=${GEN_KEY}
PROMETHEUS_DIR=${APP_DIR}/Prometheus
LUA_BIN=/usr/bin/lua5.4
LUAU_COMPILE_BIN=luau-compile
EOF
fi

echo "[5/5] Creating systemd service cukurukuk-obf..."
cat << EOF > /etc/systemd/system/cukurukuk-obf.service
[Unit]
Description=CukurukukSpy Luau VM Obfuscator API
After=network.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
EnvironmentFile=${APP_DIR}/.env
ExecStart=/usr/bin/node ${APP_DIR}/server.mjs
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now cukurukuk-obf
sleep 1
systemctl --no-pager status cukurukuk-obf || true
echo ""
echo "=== DONE! Copy values below into Vercel Environment Variables ==="
grep -E "^(OBF_API_KEY|PORT)=" "$APP_DIR/.env"
