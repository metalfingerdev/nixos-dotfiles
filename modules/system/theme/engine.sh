# theme-engine: the one place a theme is resolved and rendered (docs/adr/0003). The build's validation and
# the `theme` command both run this, so what is baked and what is applied live can't drift.
# Set by theming.nix: THEME_LIB (the jq helpers), THEME_RESOLVE (resolve.jq).
#
#   theme-engine resolve <themes.json> <payload.json> [<targets.json>]   the resolved spec, on stdout; with
#                                                           the targets, each tweak checked against its slot's type
#   theme-engine render <targets.json> <spec.json> <dir>   every target's file into <dir> (each filter gets the
#                                                           palette, $tweaks and $tokens); fails on any error
#                                                           or empty output, so a broken theme renders nothing
#   theme-engine check <targets.json> <spec.json>          tweaks for unknown targets or slots, on stderr

usage() { echo "usage: theme-engine resolve <themes> <payload> | render <targets> <spec> <dir> | check <targets> <spec>" >&2; exit 2; }

case ${1:-} in
  resolve)
    [ $# -eq 3 ] || [ $# -eq 4 ] || usage
    if [ $# -eq 4 ]; then
      jq -n -L "$THEME_LIB" --arg default "${THEME_DEFAULT_NAME:-}" --slurpfile themes "$2" --slurpfile payload "$3" --slurpfile targets "$4" -f "$THEME_RESOLVE"
    else
      jq -n -L "$THEME_LIB" --arg default "${THEME_DEFAULT_NAME:-}" --slurpfile themes "$2" --slurpfile payload "$3" -f "$THEME_RESOLVE"
    fi ;;
  render)
    [ $# -eq 4 ] || usage
    targets=$2 spec=$3 out=$4
    mkdir -p "$out"
    palette=$(mktemp)
    trap 'rm -f "$palette"' EXIT
    jq '.palette' "$spec" > "$palette"
    tokens=$(jq -c '.tokens' "$spec")
    jq -c '.[]' "$targets" | while read -r t; do
      name=$(jq -r .name <<< "$t")
      file=$(jq -r .file <<< "$t")
      tweaks=$(jq -c --arg n "$name" '.tweaks[$n] // {}' "$spec")
      if ! jq -r -L "$THEME_LIB" --argjson tweaks "$tweaks" --argjson tokens "$tokens" -f "$(jq -r .filter <<< "$t")" "$palette" > "$out/$file"; then
        echo "theme: $name failed to render" >&2
        exit 1
      fi
      [ -s "$out/$file" ] || { echo "theme: $name rendered nothing" >&2; exit 1; }
    done ;;
  check)
    [ $# -eq 3 ] || usage
    jq -r --slurpfile targets "$2" '
      ($targets[0] | map({(.name): .slots}) | add // {}) as $slots
      | (.name // "") as $theme
      | .tweaks | to_entries[] | .key as $app
      | if $slots[$app] == null then "theme \($theme): no target \"\($app)\" (its tweaks are ignored)"
        else .value | keys[] | select(. as $k | $slots[$app] | has($k) | not)
          | "theme \($theme): \($app) has no slot \"\(.)\" (theme slots \($app))" end' "$3" >&2 ;;
  *) usage ;;
esac
