#!/usr/bin/env bash
# Serve the TV board on the local network and, if cloudflared is installed,
# open a temporary public HTTPS link so phone QR codes work off the LAN.
set -euo pipefail

PORT="${1:-8765}"
DIR="$(cd "$(dirname "$0")" && pwd)"
WEB="${DIR}/src"
cd "$WEB"

# Address other devices on this network should use.
IP="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}')"
IP="${IP:-127.0.0.1}"
LAN_URL="http://${IP}:${PORT}"

CLOUDFLARED=""
if [[ -x "${HOME}/.local/bin/cloudflared" ]]; then
  CLOUDFLARED="${HOME}/.local/bin/cloudflared"
elif command -v cloudflared >/dev/null 2>&1; then
  CLOUDFLARED="$(command -v cloudflared)"
fi

if command -v fuser >/dev/null 2>&1; then
  fuser -k "${PORT}/tcp" 2>/dev/null || true
fi
pkill -f "cloudflared tunnel --url http://127.0.0.1:${PORT}" 2>/dev/null || true
sleep 0.3

write_config() {
  local public="${1:-}"
  if [[ -n "${public}" ]]; then
    printf '%s\n' "{\"lanOrigin\":\"${LAN_URL}\",\"publicOrigin\":\"${public}\"}" > "${WEB}/config.json"
  else
    printf '%s\n' "{\"lanOrigin\":\"${LAN_URL}\"}" > "${WEB}/config.json"
  fi
}

write_config ""

python3 -m http.server "${PORT}" --bind 0.0.0.0 &
HTTP_PID=$!

CF_PID=""
CF_LOG=""
cleanup() {
  kill "${HTTP_PID}" 2>/dev/null || true
  [[ -n "${CF_PID}" ]] && kill "${CF_PID}" 2>/dev/null || true
  [[ -n "${CF_LOG}" && -f "${CF_LOG}" ]] && rm -f "${CF_LOG}"
}
trap cleanup EXIT INT TERM

PUBLIC_URL=""
if [[ -n "${CLOUDFLARED}" ]]; then
  CF_LOG="$(mktemp)"
  "${CLOUDFLARED}" tunnel --url "http://127.0.0.1:${PORT}" --no-autoupdate >"${CF_LOG}" 2>&1 &
  CF_PID=$!

  echo "  Starting public phone tunnel…"
  for _ in $(seq 1 60); do
    PUBLIC_URL="$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "${CF_LOG}" 2>/dev/null | head -1 || true)"
    if [[ -n "${PUBLIC_URL}" ]]; then
      write_config "${PUBLIC_URL}"
      break
    fi
    if ! kill -0 "${CF_PID}" 2>/dev/null; then
      echo "  Tunnel process exited early. Last log:"
      tail -20 "${CF_LOG}" || true
      break
    fi
    sleep 0.5
  done
fi

echo ""
echo "  Codenames party board"
echo "  ----------------------"
echo "  On the TV, open:     ${LAN_URL}/"
if [[ -n "${PUBLIC_URL}" ]]; then
  echo "  Phone key (QR):      ${PUBLIC_URL}/"
  echo "  QR uses HTTPS so phones work even off your Wi-Fi."
else
  echo "  Phone key (LAN only): ${LAN_URL}/"
  echo "  Install cloudflared for a public QR link (see README)."
fi
echo "  Press Ctrl+C to stop."
echo ""

wait "${HTTP_PID}"
