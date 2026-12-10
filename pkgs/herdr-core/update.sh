#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
manifest="$(curl -fsSL --max-time 60 https://releases.herdr.dev/core/latest.json)"

python3 - "$script_dir/default.nix" "$manifest" <<'PY'
import base64
import json
from pathlib import Path
import re
import sys

package_path = Path(sys.argv[1])
manifest = json.loads(sys.argv[2])
version = manifest.get("version", "")
if not re.fullmatch(r"\d+\.\d+\.\d+", version):
    raise SystemExit("error: release manifest has invalid core version")

platforms = {
    "aarch64-linux": "linux-aarch64",
    "x86_64-linux": "linux-x86_64",
    "aarch64-darwin": "macos-aarch64",
    "x86_64-darwin": "macos-x86_64",
}
hashes = {}
for system, target in platforms.items():
    asset = manifest.get("targets", {}).get(target, {})
    expected_url = f"https://releases.herdr.dev/core/{version}/herdr-core-{target}.tar.gz"
    digest = asset.get("sha256", "")
    if asset.get("url") != expected_url or not re.fullmatch(r"[0-9a-f]{64}", digest):
        raise SystemExit(f"error: invalid or missing manifest artifact for {target}")
    hashes[system] = "sha256-" + base64.b64encode(bytes.fromhex(digest)).decode("ascii")

content = package_path.read_text()
content, count = re.subn(r'(?m)^(\s*version = ")[^"]+(";)$', rf'\g<1>{version}\g<2>', content, count=1)
if count != 1:
    raise SystemExit("error: failed to update herdr-core version")
for system, digest in hashes.items():
    pattern = rf'(?m)^(\s*{re.escape(system)} = \{{ target = "[^"]+"; hash = ")[^"]+("; \}};)$'
    content, count = re.subn(pattern, rf'\g<1>{digest}\g<2>', content, count=1)
    if count != 1:
        raise SystemExit(f"error: failed to update hash for {system}")
package_path.write_text(content)
print(f"Updated herdr-core to {version}")
for system, digest in hashes.items():
    print(f"- {system}: {digest}")
PY
