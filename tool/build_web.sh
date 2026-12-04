#!/usr/bin/env bash
# Compila la web en release, sin CDN de recursos (D3, D13).
# Uso: tool/build_web.sh [--dart-define=E2E=true]
# Para probar la recarga sin red, servir build/web y abrir /#/pokemon/25 con DevTools en Offline.
set -euo pipefail

cd "$(dirname "$0")/.."

if command -v fvm >/dev/null 2>&1; then
  FLUTTER=(fvm flutter)
else
  FLUTTER=("$HOME/fvm/versions/3.35.7/bin/flutter")
fi

"${FLUTTER[@]}" build web --release --no-web-resources-cdn "$@"
