#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
repo="earendil-works/pi"

for tool in curl jq python3; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "error: requires $tool in PATH" >&2
    exit 1
  }
done

latest_tag="$(curl -fsSL "https://api.github.com/repos/${repo}/releases/latest" | jq -er '.tag_name')"
version="${latest_tag#v}"

readarray -t current_versions < <(python3 - "$repo_root/pkgs/pi/default.nix" "$repo_root/pkgs/pi-node/default.nix" <<'PY'
from pathlib import Path
import re
import sys

for name in sys.argv[1:]:
    content = Path(name).read_text()
    match = re.search(r'(?m)^\s*version = "([^"]+)";', content)
    if not match:
        raise SystemExit(f"error: could not read version from {name}")
    print(match.group(1))
PY
)

if [[ "${current_versions[0]}" == "$version" && "${current_versions[1]}" == "$version" ]]; then
  echo "Pi packages are already up to date (${version})."
  exit 0
fi

echo "Updating Pi packages: ${current_versions[0]}, ${current_versions[1]} -> ${version}"
bash "$repo_root/pkgs/pi/update.sh" "$version"
bash "$repo_root/pkgs/pi-node/update.sh" "$version"
