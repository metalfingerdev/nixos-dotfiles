#!/usr/bin/env bash
# Every target's filter on every preset, no tweaks, into <outdir>/<preset>/<filter path>: what the
# filters render today. Run from the repo: tests/theme/render.sh <outdir> [<repo root>]
# Needs jq (nix shell nixpkgs#jq) and the flake's quickshell input (for palettes.json).
set -euo pipefail
out=$1 root=${2:-.}
qs=$(nix eval --raw --impure --expr "(builtins.getFlake (toString $PWD)).inputs.quickshell.outPath")
for p in $(jq -r 'keys[]' "$qs/palettes.json"); do
  mkdir -p "$out/$p"
  jq -c --arg p "$p" '.[$p]' "$qs/palettes.json" > "$out/$p/palette.json"
  for f in $(cd "$root" && find modules -name '*.jq' -not -path '*/jq/*' -not -name resolve.jq | sort); do
    jq -r -L "$root/modules/system/theme/jq" --argjson tweaks '{}' -f "$root/$f" "$out/$p/palette.json" \
      > "$out/$p/$(echo "$f" | tr / _)"
  done
done
