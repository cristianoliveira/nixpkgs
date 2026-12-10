#!/usr/bin/env bash
set -euo pipefail

repo="earendil-works/pi"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
package_file="${script_dir}/default.nix"
readme="$(cd "${script_dir}/../.." && pwd)/README.md"

for tool in curl jq nix python3; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "error: requires $tool in PATH" >&2
    exit 1
  }
done

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <version>" >&2
  exit 1
fi

version="${1#v}"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]; then
  echo "error: invalid release version: $version" >&2
  exit 1
fi

tag="v${version}"
commit="$(curl -fsSL "https://api.github.com/repos/${repo}/commits/${tag}" | jq -er '.sha')"
source_url="https://github.com/${repo}/archive/refs/tags/${tag}.tar.gz"
source_json="$(nix store prefetch-file --unpack --json "$source_url")"
source_hash="$(jq -er '.hash' <<<"$source_json")"
source_path="$(jq -er '.storePath' <<<"$source_json")"
model_url="https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${version}.tgz"
model_hash="$(nix store prefetch-file --json "$model_url" | jq -er '.hash')"
npm_hash="$(nix run nixpkgs#prefetch-npm-deps -- "$source_path/package-lock.json" | tail -n 1)"

python3 - "$package_file" "$readme" "$version" "$commit" "$source_hash" "$model_hash" "$npm_hash" <<'PY'
from pathlib import Path
import re
import sys

package_file, readme_file, version, commit, source_hash, model_hash, npm_hash = sys.argv[1:]
package_path = Path(package_file)
content = package_path.read_text()

replacements = [
    (r'(?m)^(\s*version = ")[^"\n]+(";)$', rf'\g<1>{version}\g<2>', "version"),
    (r'(?s)(url = "https://registry\.npmjs\.org/@earendil-works/pi-ai/-/pi-ai-\$\{version\}\.tgz";\s*hash = ")[^"]+(";)', rf'\g<1>{model_hash}\g<2>', "model-data hash"),
    (r'(?m)^(\s*# Pin the commit referenced by the )v[^ ]+( release tag\.)$', rf'\g<1>v{version}\g<2>', "release comment"),
    (r'(?s)(rev = ")[^"]+(";\s*hash = ")[^"]+(";)', rf'\g<1>{commit}\g<2>{source_hash}\g<3>', "source revision and hash"),
    (r'(?m)^(\s*npmDepsHash = ")[^"\n]+(";)$', rf'\g<1>{npm_hash}\g<2>', "npm dependencies hash"),
]

for pattern, replacement, name in replacements:
    content, count = re.subn(pattern, replacement, content, count=1)
    if count != 1:
        raise SystemExit(f"error: failed to update {name} in {package_path}")
package_path.write_text(content)

readme_path = Path(readme_file)
readme = readme_path.read_text()
readme, count = re.subn(
    r'(`pi` and `pi-node` are packaged at version )[^.]+(?:\.[^.]+){2}(\.)',
    rf'\g<1>{version}\g<2>',
    readme,
    count=1,
)
if count != 1:
    raise SystemExit(f"error: failed to update Pi version in {readme_path}")
readme_path.write_text(readme)
PY

echo "Updated pi-node to ${version} (${commit})"
echo "- source: ${source_hash}"
echo "- model data: ${model_hash}"
echo "- npm dependencies: ${npm_hash}"
