#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND_DIR="$ROOT_DIR/backend"
WEB_DIR="$ROOT_DIR/lavanderia_app/build/web"

if [[ ! -d "$BACKEND_DIR/.venv" ]]; then
  echo "Criando ambiente virtual da API..."
  python3 -m venv "$BACKEND_DIR/.venv"
  "$BACKEND_DIR/.venv/bin/pip" install -r "$BACKEND_DIR/requirements.txt"
fi

if [[ ! -d "$WEB_DIR" ]]; then
  echo "Compilando versão Web do Flutter..."
  (cd "$ROOT_DIR/lavanderia_app" && flutter build web --release)
fi

cleanup() {
  echo ""
  echo "Encerrando servidores locais..."
  kill "${API_PID:-}" "${WEB_PID:-}" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

echo "Iniciando FastAPI em http://0.0.0.0:8000 ..."
(cd "$BACKEND_DIR" && "$BACKEND_DIR/.venv/bin/uvicorn" app.main:app --host 0.0.0.0 --port 8000) &
API_PID=$!

echo "Iniciando versão Web em http://localhost:8080 ..."
python3 -m http.server 8080 --directory "$WEB_DIR" &
WEB_PID=$!

echo "Tudo pronto! API: http://localhost:8000/docs | Web App: http://localhost:8080"
wait
