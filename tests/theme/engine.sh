#!/usr/bin/env bash
# The theme command, end to end, in a throwaway home (docs/adr/0003). Nothing outside it is touched: no
# reloads, and targets with absolute paths (the greeter's) are moved into the test home.
# Run from the repo after a build: tests/theme/engine.sh [<path to the built theme command>]
set -euo pipefail
theme=${1:-$(readlink -f result)/sw/bin/theme}
[ -x "$theme" ] || { echo "no theme command at $theme (build .#omen first)" >&2; exit 2; }
t=$(mktemp -d)
trap '[ -n "${KEEP_TMP:-}" ] || rm -rf "$t"' EXIT
targets=$(grep -o '/nix/store/[^ }]*theme-targets.json' "$theme" | head -1)
shipped=$(grep -o '/nix/store/[^ }]*-themes.json' "$theme" | head -1)
jq --arg h "$t/home" 'map(if (.path | startswith("/")) then .path = ("~/abs" + .path) else . end)' "$targets" > "$t/targets.json"
# nord and rose: palettes kept for the tests (fixtures.json), not shipped
jq --slurpfile f "$(dirname "$0")/fixtures.json" '. + $f[0] | .nord.tokens = .mocha.tokens | .rose.tokens = .mocha.tokens
    | .nord.apps.kitty.color1 = "#ff5555"
    | .mine = {label: "Mine", extends: "nord", palette: {bad: "mix(@bad,#ffffff,0.2)"}, apps: {kitty: {cursor: "@warn", colr1: "#000000"}}}
    | .loopa = {extends: "loopb"} | .loopb = {extends: "loopa"}
    | .badhex = {extends: "nord", apps: {kitty: {color2: "red"}}}
    | .ownroles = {extends: "nord", roles: (.rose.roles)}
    | .badtoken = {extends: "nord", tokens: {shape: {radius: "big"}}}
    | .nomaterial = {extends: "nord", tokens: {surfaces: {island: "nothing"}}}
    | .nordlight = {extends: "nord", variantOf: "nord", roles: (.nord.roles + {dark: false, surface: "#f5f6f8", text: "#2e3440"}), apps: {kitty: {color1: null}}}
    | .liquidcards = {extends: "nord", tokens: {materials: {g: {kind: "liquid", opacity: 0.7}}, surfaces: {cards: "g", terminal: "g"}}}' "$shipped" > "$t/themes.json"
chmod 444 "$t/themes.json"   # read-only, as the store's is
state=$t/home/.local/state/theme
th() { env HOME="$t/home" THEME_STATE="$state" THEME_USER_DIR="$t/home/.local/share/theme/themes" THEME_TWEAKS="$t/home/.local/share/theme/tweaks" EDITOR=true THEME_NO_RELOAD=1 THEME_TARGETS="${TG:-$t/targets.json}" \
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
for p in mocha marin colorshift aero retro; do KEEP=1 th set "$p" 2> /dev/null; done
check "gc: current, previous and 1 more" '[ "$(find "$state/gen" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 3 ]'
th reset 2> /dev/null
check "reset: the build's default" '[ -d "$state/current" ] && [ -f "$state/current/kitty.conf" ]'

# user themes
th new mine2 --from nord > /dev/null
f=$t/home/.local/share/theme/themes/mine2.json
check "new: a user theme extending nord" '[ "$(jq -r .extends "$f")" = nord ]'
jq '.apps.kitty.color1 = "#00ff00"' "$f" > "$f.n" && mv "$f.n" "$f"
th set mine2 2> "$t/err"
check "user theme: applied, with its tweak" 'grep -qx "color1 #00ff00" "$state/current/kitty.conf"'
check "list --json: marks it as the user's" '[ "$(th list --json | jq -r ".[] | select(.name == \"mine2\") | .source")" = user ]'
jq '.apps.kitty.colr1 = "#000000"' "$f" > "$f.n" && mv "$f.n" "$f"
th validate mine2 > /dev/null 2> "$t/err"
check "validate: reports a typo'd slot (and still passes)" 'grep -q "no slot \"colr1\"" "$t/err"'
jq '.apps.kitty.color2 = "#12345"' "$f" > "$f.n" && mv "$f.n" "$f"
check "validate: refuses a bad hex" '! th validate mine2 > /dev/null 2> "$t/err" && grep -q "apps.kitty.color2: \"#12345\" is not a colour" "$t/err"'
jq 'del(.apps.kitty.color2)' "$f" > "$f.n" && mv "$f.n" "$f"
echo '{"apps": {"kitty": {"color3": "#abcdef"}}}' > "$t/home/.local/share/theme/themes/_generated.json"
echo "$nord" | th apply - 2> /dev/null
check "_generated: tweaks an unnamed palette" 'grep -qx "color3 #abcdef" "$state/current/kitty.conf"'
echo '{"label": "Nord (shadowed)", "roles": '"$nord"', "apps": {"kitty": {"color4": "#010101"}}}' > "$t/home/.local/share/theme/themes/nord.json"
th set nord 2> /dev/null
check "a user theme shadows a shipped one" 'grep -qx "color4 #010101" "$state/current/kitty.conf" && ! grep -qx "color1 #ff5555" "$state/current/kitty.conf"'

# tweaks: the third layer, kept per theme
rm "$t/home/.local/share/theme/themes/nord.json"
th set nord 2> /dev/null
th tweak '{"apps": {"kitty": {"color5": "#0a0b0c"}}}' 2> /dev/null
tw=$t/home/.local/share/theme/tweaks/nord.json
check "tweak: kept in nord's file, applied over the shipped one" '[ -e "$tw" ] && grep -qx "color5 #0a0b0c" "$state/current/kitty.conf" && grep -qx "color1 #ff5555" "$state/current/kitty.conf"'
check "tweak: theme list marks it" 'th list | grep -qx "nord (tweaked)"'
th set rose 2> /dev/null; th set nord 2> /dev/null
check "tweak: back on the theme, it returns" 'grep -qx "color5 #0a0b0c" "$state/current/kitty.conf"'
check "tweak: a broken one is refused, the file kept" '! th tweak "{\"apps\": {\"kitty\": {\"color6\": \"nope\"}}}" 2> /dev/null && [ "$(jq -c . "$tw")" = "{\"apps\":{\"kitty\":{\"color5\":\"#0a0b0c\"}}}" ]'
check "export: Nix for the user module" '[ "$(th export nord)" = "theme.themes.nord = { apps = { kitty = { color5 = \"#0a0b0c\"; }; }; };" ]'
th tweak '{"apps": {"kitty": {"color5": null}}}' 2> /dev/null
check "tweak: null removes it (and the empty file)" '[ ! -e "$tw" ] && ! grep -qx "color5 #0a0b0c" "$state/current/kitty.conf"'

# tokens (docs/theming-contract.md)
th set nord 2> /dev/null
check "tokens: kitty's font from type.mono" 'grep -qx "font_family $(jq -r .mocha.tokens.type.mono "$t/themes.json")" "$state/current/kitty.conf"'
check "tokens: an app exception still wins (nord's color1)" 'grep -qx "color1 #ff5555" "$state/current/kitty.conf"'
check "tokens: a bad kind is refused" '! th set badtoken 2> "$t/err" && grep -q "tokens.shape.radius" "$t/err"'
check "tokens: a surface naming no material is refused" '! th set nomaterial 2> "$t/err" && grep -q "no material" "$t/err"'
th set liquidcards 2> /dev/null
check "materials: a kind a surface can't draw steps down (cards: liquid -> translucent)" '[ "$(th get | jq -r .tokens.surfaces.cards.kind)" = translucent ] && [ "$(th get | jq -r .tokens.surfaces.terminal.kind)" = blur ]'
check "materials: the island takes the cards' opacity" '[ "$(jq -r ".values[\"island.surfaceAlpha\"]" "$state/current/island.json")" = 0.7 ]'
th set ownroles 2> /dev/null
check "extends: a theme's own roles beat its base's" '[ "$(th get | jq -r .palette.primary)" = "$(jq -r .rose.roles.primary "$t/themes.json")" ]'
th set nord 2> /dev/null
th tweak '{"tokens": {"shape": {"radius": 3}}}' 2> /dev/null
check "tweak: a token, for every app (Hyprland's rounding)" 'grep -q "rounding = 3," "$state/current/hyprland.lua"'
th tweak --clear nord 2> /dev/null
m=$(th get | jq -r .tokens.surfaces.windows.name)
th tweak "{\"tokens\": {\"materials\": {\"$m\": {\"opacity\": 0.7}}}}" 2> /dev/null
check "tweak: a material (the island's glass sliders), for Hyprland and the island alike" 'grep -q "active_opacity = 0.7," "$state/current/hyprland.lua" && [ "$(jq -r ".values[\"glass.activeOpacity\"]" "$state/current/island.json")" = 0.7 ] && [ "$(jq -r ".slots[\"glass.activeOpacity\"]" "$state/current/island.json")" = "tokens.materials.$m.opacity" ]'
th tweak --clear nord 2> /dev/null
g=$(th get | jq -r .tokens.surfaces.windows.name)
th tweak "{\"tokens\": {\"materials\": {\"$g\": {\"glass\": {\"refraction_strength\": 2.5, \"fresnel_color\": \"#336699\"}}}}}" 2> /dev/null
check "glass: a material's fine-tuning reaches its preset" 'grep "theme_windows" "$state/current/hyprland.lua" | grep -q "refraction_strength = 2.5, fresnel_color = 0x336699ff"'
check "glass: a value that isn't a number, switch or colour is refused" '! th tweak "{\"tokens\": {\"materials\": {\"$g\": {\"glass\": {\"x\": [1]}}}}}" 2> /dev/null'
th tweak --clear nord 2> /dev/null
# light and dark partners
th set nordlight 2> /dev/null
check "partner: a null drops what its look set (nord's color1)" '! grep -qx "color1 #ff5555" "$state/current/kitty.conf"'
check "partner: theme list names the pair both ways" '[ "$(th list --json | jq -r ".[] | select(.name == \"nord\") | .pair")" = nordlight ] && [ "$(th list --json | jq -r ".[] | select(.name == \"nordlight\") | .pair")" = nord ]'
# refresh: a generation from another build is rendered again, one from this build left alone
gen=$(readlink -f "$state/current")
th refresh 2> "$t/err"
check "refresh: this build's generation is left alone" '[ "$(readlink -f "$state/current")" = "$gen" ] && [ ! -s "$t/err" ]'
echo "an older build" > "$gen/build"
th refresh 2> "$t/err"
check "refresh: an older build's is rendered again" 'grep -q "rendering it again" "$t/err" && [ "$(cat "$(readlink -f "$state/current")/build")" != "an older build" ]'

# a reload spanning lines runs whole (only a fake target, so nothing live is touched)
jq '[.[] | select(.name == "kitty") | .reload = "a=1\nb=2\n[ \"$a$b\" = 12 ] && touch \"$HOME/reloaded\""]' "$t/targets.json" > "$t/reload.json"
env HOME="$t/home" THEME_STATE="$state" THEME_TARGETS="$t/reload.json" THEME_THEMES="$t/themes.json" "$theme" set rose 2> /dev/null
check "a multi-line reload runs as one script" '[ -e "$t/home/reloaded" ]'

# only what changed reloads; a failure is kept (theme status), the switch still made
jq --arg l "$t/home/log" '[(.[] | select(.name == "kitty") | .reload = "echo kitty >> \($l)"),
     (.[] | select(.name == "hyprland") | .name = "fixed" | .file = "fixed" | .filter = "'"$t"'/fixed.jq" | .reload = "echo fixed >> \($l)"),
     (.[] | select(.name == "nvim") | .name = "broken" | .reload = "echo nope >&2; exit 4")]' "$t/targets.json" > "$t/changed.json"
echo '"same for every theme"' > "$t/fixed.jq"
sw() { env HOME="$t/home" THEME_STATE="$state" THEME_TARGETS="$t/changed.json" THEME_THEMES="$t/themes.json" "$theme" set "$1" 2> /dev/null; }
sw rose; : > "$t/home/log"; sw nord
check "a changed file reloads, an unchanged one doesn't" '[ "$(sort "$t/home/log" | tr "\n" " ")" = "kitty " ]'
check "status: the failure and its words" '[ "$(env THEME_STATE="$state" "$theme" status --json | jq -r ".targets[] | select(.name == \"broken\") | \"\(.ok) \(.error)\"")" = "false nope" ]'
check "status: the switch still made" '[ "$(env THEME_STATE="$state" "$theme" status --json | jq -r .name)" = nord ]'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
