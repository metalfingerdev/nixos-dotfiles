#!/usr/bin/env bash
# The theme command, end to end, in a throwaway home (docs/adr/0003). Nothing outside it is touched: no
# island, no reloads, and targets with absolute paths (the greeter's) are moved into the test home.
# Run from the repo after a build: tests/theme/engine.sh [<path to the built theme command>]
set -euo pipefail
theme=${1:-$(readlink -f result)/sw/bin/theme}
[ -x "$theme" ] || { echo "no theme command at $theme (build .#omen first)" >&2; exit 2; }
t=$(mktemp -d)
trap '[ -n "${KEEP_TMP:-}" ] || rm -rf "$t"' EXIT
targets=$(grep -o '/nix/store/[^ }]*theme-targets.json' "$theme" | head -1)
shipped=$(grep -o '/nix/store/[^ }]*-themes.json' "$theme" | head -1)
jq --arg h "$t/home" 'map(if (.path | startswith("/")) then .path = ("~/abs" + .path) else . end)' "$targets" > "$t/targets.json"
jq '.nord.apps.kitty.color1 = "#ff5555"
    | .mine = {label: "Mine", extends: "nord", palette: {bad: "mix(@bad,#ffffff,0.2)"}, apps: {kitty: {cursor: "@warn", colr1: "#000000"}}}
    | .loopa = {extends: "loopb"} | .loopb = {extends: "loopa"}
    | .badhex = {extends: "nord", apps: {kitty: {color2: "red"}}}' "$shipped" > "$t/themes.json"
state=$t/home/.local/state/theme
th() { env HOME="$t/home" THEME_STATE="$state" THEME_NO_ISLAND=1 THEME_NO_RELOAD=1 THEME_TARGETS="${TG:-$t/targets.json}" \
  THEME_THEMES="$t/themes.json" THEME_KEEP="${KEEP:-5}" "$theme" "$@"; }
pass=0 fail=0
ok() { echo "ok   $1"; pass=$((pass + 1)); }
no() { echo "FAIL $1"; fail=$((fail + 1)); }
check() { if eval "$2"; then ok "$1"; else no "$1"; fi; }
cur() { readlink "$state/current"; }
nord=$(jq -c '.nord.roles' "$t/themes.json")

th set nord 2> /dev/null
check "named preset: current is a generation" '[[ $(cur) == "$state/gen/"* ]]'
check "named preset: its tweak" 'grep -qx "color1 #ff5555" "$state/current/kitty.conf"'
check "named preset: the spec is kept" '[ "$(th get | jq -r .name)" = nord ]'
echo "$nord" | th apply - 2> /dev/null
check "unnamed palette: no tweak" 'grep -qx "color1 #bf616a" "$state/current/kitty.conf"'
first=$(cur)
check "copy target: nvim's file copied to its path" 'cmp -s "$state/current/nvim.lua" "$state/nvim.lua"'
th set mine 2> "$t/err"
check "extends: the leaf's tweak and the base's" 'grep -qx "color1 #ff5555" "$state/current/kitty.conf" && grep -qx "cursor #ebcb8b" "$state/current/kitty.conf"'
check "extends: role override applies" '[ "$(th get | jq -r .palette.bad)" = "#cc8188" ]'
check "unknown slot: warns, still applies" 'grep -q "no slot \"colr1\"" "$t/err" && [ "$(th get | jq -r .name)" = mine ]'
before=$(cur)
check "cycle: refused" '! th set loopa 2> /dev/null'
check "bad hex: refused" '! th set badhex 2> /dev/null'
check "refusals left current alone" '[ "$(cur)" = "$before" ]'
th back 2> /dev/null
check "back: the previous theme" '[ "$(cur)" = "$first" ]'
th set nord 2> /dev/null
th set nord 2> "$t/err"
check "re-apply: the generation is reused" 'grep -q "reusing" "$t/err"'
jq '(.[] | select(.name == "hyprland") | .filter) = "'"$t"'/boom.jq"' "$t/targets.json" > "$t/broken.json"
echo 'error("boom")' > "$t/boom.jq"
before=$(cur)
check "failing filter: refused" '! TG=$t/broken.json th set rose 2> /dev/null'
check "failing filter: current untouched" '[ "$(cur)" = "$before" ] && [ -z "$(find "$state/gen" -name "*.tmp")" ]'
for p in blue forest graphite midnight paper; do KEEP=1 th set "$p" 2> /dev/null; done
check "gc: current, previous and 1 more" '[ "$(find "$state/gen" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 3 ]'
th reset 2> /dev/null
check "reset: the build's default" '[ -d "$state/current" ] && [ -f "$state/current/kitty.conf" ]'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
