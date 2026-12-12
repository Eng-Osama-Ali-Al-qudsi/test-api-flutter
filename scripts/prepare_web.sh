#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
release='https://github.com/simolus3/drift/releases/download/drift-2.35.4'
fetch() {
  local name="$1" hash="$2" dest="web/$1"
  if [[ -f "$dest" ]] && echo "$hash  $dest" | sha256sum --check --status; then
    echo "Already verified: $name"; return
  fi
  curl -fL --retry 2 "$release/$name" -o "$dest.download"
  echo "$hash  $dest.download" | sha256sum --check
  mv "$dest.download" "$dest"
}
fetch drift_worker.js 48c950cd8e3bc3cddb34816c860e228be8832bef07a297c27e9907c057ff8162
fetch sqlite3.wasm e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9
