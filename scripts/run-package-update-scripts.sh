#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
registry="${PACKAGE_UPDATE_REGISTRY:-${repo_root}/.github/package-update-scripts.tsv}"

if [[ ! -f "$registry" ]]; then
  echo "error: package update registry not found: $registry" >&2
  exit 1
fi

packages=()
while IFS=$'\t' read -r name script attributes paths; do
  [[ -z "$name" || "$name" == \#* ]] && continue
  if [[ -z "$script" || -z "$attributes" || -z "$paths" ]]; then
    echo "error: invalid registry row for ${name:-<unnamed>}" >&2
    exit 1
  fi

  script_path="${repo_root}/${script}"
  if [[ ! -f "$script_path" ]]; then
    echo "error: update script for ${name} does not exist: ${script}" >&2
    exit 1
  fi

  echo "::group::Update ${name}"
  bash "$script_path"
  echo "::endgroup::"

  IFS=',' read -ra tracked_paths <<<"$paths"
  changed=false
  for path in "${tracked_paths[@]}"; do
    if [[ -n "$(git -C "$repo_root" status --porcelain -- "$path")" ]]; then
      changed=true
      break
    fi
  done

  if [[ "$changed" == true ]]; then
    IFS=',' read -ra build_attributes <<<"$attributes"
    packages+=("${build_attributes[@]}")
  fi
done < "$registry"

if ((${#packages[@]} == 0)); then
  echo "No registered package updates found."
  echo "has-updates=false" >> "${GITHUB_OUTPUT:-/dev/null}"
  exit 0
fi

# Preserve registration order while avoiding duplicate flake attributes.
unique_packages=()
declare -A seen=()
for package in "${packages[@]}"; do
  if [[ -z "${seen[$package]+x}" ]]; then
    seen[$package]=1
    unique_packages+=("$package")
  fi
done

package_list="$(IFS=,; echo "${unique_packages[*]}")"
echo "Updated packages: ${package_list}"
echo "has-updates=true" >> "${GITHUB_OUTPUT:-/dev/null}"
echo "packages=${package_list}" >> "${GITHUB_OUTPUT:-/dev/null}"
