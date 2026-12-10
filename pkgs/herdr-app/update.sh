#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "${script_dir}/../.." && pwd)"
manifest_url="https://releases.herdr.dev/app/latest.json"
manifest="$(curl -fsSL --max-time 60 "$manifest_url")"

python3 - "$script_dir/default.nix" "$repo_root/pkgs/herdr-core/default.nix" "$repo_root/README.md" "$manifest" <<'PY'
import base64
import json
from pathlib import Path
import re
import sys

package_file, core_file, readme_file, raw_manifest = sys.argv[1:]
manifest = json.loads(raw_manifest)
version = manifest.get("version", "")
core_min = manifest.get("core_min", "")
if not re.fullmatch(r"\d+\.\d+\.\d+", version) or not re.fullmatch(r"\d+\.\d+\.\d+", core_min):
    raise SystemExit("error: release manifest has invalid app/core versions")

core_content = Path(core_file).read_text()
core_match = re.search(r'(?m)^\s*version = "([^"]+)";', core_content)
if not core_match:
    raise SystemExit("error: could not read herdr-core version")
if tuple(map(int, core_match.group(1).split("."))) < tuple(map(int, core_min.split("."))):
    raise SystemExit(f"error: herdr-core {core_match.group(1)} is older than required {core_min}")

platforms = {
    "aarch64-linux": "linux-aarch64",
    "x86_64-linux": "linux-x86_64",
    "aarch64-darwin": "macos-aarch64",
}
hashes = {}
for system, target in platforms.items():
    asset = manifest.get("targets", {}).get(target, {})
    expected_url = f"https://releases.herdr.dev/app/{version}/herdr-app-{target}.tar.gz"
    digest = asset.get("sha256", "")
    if asset.get("url") != expected_url or not re.fullmatch(r"[0-9a-f]{64}", digest):
        raise SystemExit(f"error: invalid or missing manifest artifact for {target}")
    hashes[system] = "sha256-" + base64.b64encode(bytes.fromhex(digest)).decode("ascii")

package_path = Path(package_file)
content = package_path.read_text()
content, count = re.subn(r'(?m)^(\s*version = ")[^"]+(";)$', rf'\g<1>{version}\g<2>', content, count=1)
if count != 1:
    raise SystemExit("error: failed to update herdr-app version")
for system, digest in hashes.items():
    pattern = rf'(?m)^(\s*{re.escape(system)} = ")[^"]+(";)$'
    content, count = re.subn(pattern, rf'\g<1>{digest}\g<2>', content, count=1)
    if count != 1:
        raise SystemExit(f"error: failed to update hash for {system}")
package_path.write_text(content)

readme_path = Path(readme_file)
readme = readme_path.read_text()
readme, count = re.subn(
    r'(The app is packaged at version )\d+\.\d+\.\d+( for Linux and Apple Silicon macOS\.)',
    rf'\g<1>{version}\g<2>',
    readme,
    count=1,
)
if count != 1:
    raise SystemExit("error: failed to update herdr-app version in README")
readme_path.write_text(readme)

print(f"Updated herdr-app to {version} (core >= {core_min})")
for system, digest in hashes.items():
    print(f"- {system}: {digest}")
PY
