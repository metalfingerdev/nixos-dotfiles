# theme: the run-time engine for producers and people (docs/adr/0002, 0003). Set by theming.nix:
# THEME_TARGETS (targets.json), THEME_THEMES (themes.json), THEME_DEFAULT (the baked default's folder),
# THEME_DEFAULT_NAME. For tests: THEME_STATE (the state folder), THEME_TARGETS and THEME_THEMES (other
# lists), THEME_NO_ISLAND (don't ask the island), THEME_NO_RELOAD (no prepare or reload: no live app touched).

state=${THEME_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/theme}
targets=$THEME_TARGETS
themes=$THEME_THEMES
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

where() { case $1 in \~/*) echo "$HOME/${1#\~/}" ;; *) echo "$1" ;; esac; }
die() { echo "theme: $*" >&2; exit 1; }
# Tell a running island to take this preset (it then hands its palette back); fails without one.
island() { [ -n "${THEME_NO_ISLAND:-}" ] && return 1; out=$(quickshell ipc call island palette "$1" 2> /dev/null) && [ -z "$out" ]; }
is_preset() { jq -e --arg n "$1" '.[$n].roles != null' "$themes" > /dev/null; }
exists() { jq -e --arg n "$1" '.[$n] != null' "$themes" > /dev/null; }
reload() {
  [ -z "${THEME_NO_RELOAD:-}" ] || return 0
  jq -r '.[].reload | select(. != "")' "$targets" | while read -r cmd; do sh -c "$cmd" > /dev/null 2>&1 || true; done
}

# A payload resolved and rendered into $work/out, the spec into $work/spec.json; nothing outside $work changes.
build() {
  jq -e '(.surface and .primary and .text) or ((.name // "") != "")' "$1" > /dev/null \
    || die "not a palette (it needs surface, primary and text, or a theme name)"
  theme-engine resolve "$themes" "$1" > "$work/spec.json" || die "could not resolve the theme"
  theme-engine check "$targets" "$work/spec.json"
  rm -rf "$work/out"
  theme-engine render "$targets" "$work/spec.json" "$work/out" || die "rendering failed; nothing was changed"
}

# Rendered files into the paths apps read (each file atomically), the spec kept, apps reloaded.
activate() {
  mkdir -p "$state"
  jq -c '.[]' "$targets" | while read -r t; do
    prep=$(jq -r .prepare <<< "$t")
    [ -z "$prep" ] || [ -n "${THEME_NO_RELOAD:-}" ] || sh -c "$prep" > /dev/null 2>&1 || true
    dest=$(where "$(jq -r .path <<< "$t")")
    mkdir -p "$(dirname "$dest")"
    cp "$work/out/$(jq -r .file <<< "$t")" "$dest.tmp"
    mv -f "$dest.tmp" "$dest"
  done
  cp "$work/spec.json" "$state/spec.json.tmp" && mv -f "$state/spec.json.tmp" "$state/spec.json"
  jq '.palette' "$work/spec.json" > "$state/palette.json.tmp" && mv -f "$state/palette.json.tmp" "$state/palette.json"
  reload
}

payload_of() { jq -n --arg n "$1" '{name: $n}' > "$work/payload.json"; }

case ${1:-} in
  set)
    [ -n "${2:-}" ] || die "usage: theme set <theme> | theme set - (a palette on stdin)"
    if [ "$2" = - ]; then cat > "$work/payload.json"
    else
      exists "$2" || die "no theme $2 (theme list)"
      # the island decides while it runs: it takes a preset and hands its palette back (theme apply)
      if is_preset "$2" && island "$2"; then exit 0; fi
      is_preset "$2" || echo "theme: the island can't take \"$2\" yet, so its own colours stay as they are" >&2
      payload_of "$2"
    fi
    build "$work/payload.json" && activate ;;
  apply)
    [ -n "${2:-}" ] || die "usage: theme apply <palette file> | theme apply -"
    if [ "$2" = - ]; then cat > "$work/payload.json"; else cp "$2" "$work/payload.json"; fi
    build "$work/payload.json" && activate ;;
  show)
    [ -n "${2:-}" ] || die "usage: theme show <theme>"
    exists "$2" || die "no theme $2 (theme list)"
    payload_of "$2"
    theme-engine resolve "$themes" "$work/payload.json" | jq '{name, label, chain, palette, tweaks}' ;;
  slots)
    if [ -n "${2:-}" ]; then jq -r --arg n "$2" '.[] | select(.name == $n) | .slots[]' "$targets"
    else jq -r '.[] | "\(.name): \(.slots | join(" "))"' "$targets"; fi ;;
  validate)
    names=${2:-$(jq -r 'keys[] | select(startswith("_") | not)' "$themes")}
    for n in $names; do
      exists "$n" || die "no theme $n"
      payload_of "$n"
      build "$work/payload.json"
      echo "$n: ok"
    done ;;
  reset)   # back to the build's default: the live files go, the seeded links come back
    island "$THEME_DEFAULT_NAME" || true
    jq -r '.[].path' "$targets" | while read -r p; do rm -f "$(where "$p")"; done
    rm -f "$state/palette.json" "$state/spec.json"
    systemd-tmpfiles --user --create > /dev/null 2>&1 || true
    reload ;;
  get) cat "$state/spec.json" 2> /dev/null || cat "$THEME_DEFAULT/spec.json" ;;
  list)
    if [ "${2:-}" = --json ]; then
      jq '[to_entries[] | select(.key | startswith("_") | not)
           | {name: .key, label: (.value.label // .key), extends: (.value.extends // null), source: "preset"}]' "$themes"
    else jq -r 'keys[] | select(startswith("_") | not)' "$themes"; fi ;;
  *) die "usage: theme set <theme>|-, apply <file>|-, show <theme>, slots [<target>], validate [<theme>], list [--json], get, reset" ;;
esac
