# theme: the run-time engine for producers and people (docs/adr/0002, 0003). Set by theming.nix:
# THEME_TARGETS (targets.json), THEME_THEMES (themes.json), THEME_DEFAULT (the baked default generation),
# THEME_DEFAULT_NAME, THEME_KEEP (generations kept besides current and previous). For tests: THEME_STATE
# (the state folder), THEME_TARGETS and THEME_THEMES (other lists), THEME_USER_DIR (user themes),
# THEME_NO_ISLAND (don't ask the island), THEME_NO_RELOAD (no prepare or reload: no live app touched).
#
# A switch renders every target into one generation, gen/<hash>, and only then points `current` at it
# (atomically, the old one kept as `previous`): a theme that fails to render changes nothing.

state=${THEME_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/theme}
targets=$THEME_TARGETS
# a person's own themes: their data, so ~/.local/share, not ~/.config (docs/adr/0001)
userdir=${THEME_USER_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/theme/themes}
keep=${THEME_KEEP:-5}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The shipped themes with the person's on top: <name>.json in $userdir, a whole theme each, shadowing a
# shipped one of the same name (marked `user` for theme list).
themes=$work/themes.json
cp "$THEME_THEMES" "$themes"
for f in "$userdir"/*.json; do
  [ -e "$f" ] || continue
  n=$(basename "$f" .json)
  jq -e 'type == "object"' "$f" > /dev/null 2>&1 || { echo "theme: $f is not a JSON object, skipped" >&2; continue; }
  jq --arg n "$n" --slurpfile u "$f" '.[$n] = ($u[0] + {user: true})' "$themes" > "$themes.new" && mv "$themes.new" "$themes"
done

where() { case $1 in \~/*) echo "$HOME/${1#\~/}" ;; *) echo "$1" ;; esac; }
die() { echo "theme: $*" >&2; exit 1; }
note() { echo "theme: $*" >&2; }
# Tell a running island to take this preset (it then hands its palette back); fails without one.
island() { [ -n "${THEME_NO_ISLAND:-}" ] && return 1; out=$(quickshell ipc call island palette "$1" 2> /dev/null) && [ -z "$out" ]; }
is_preset() { jq -e --arg n "$1" '.[$n].roles != null' "$themes" > /dev/null; }
exists() { jq -e --arg n "$1" '.[$n] != null' "$themes" > /dev/null; }
reload() {
  [ -z "${THEME_NO_RELOAD:-}" ] || return 0
  # each reload whole, as JSON (a reload may span lines: read line by line, its lines ran apart)
  jq -c '.[].reload | select(. != "")' "$targets" | while read -r cmd; do
    sh -c "$(jq -r . <<< "$cmd")" > /dev/null 2>&1 || true
  done
}
# Point $1 (a link in $state) at $2, atomically.
point() { ln -sfn "$2" "$state/$1.new" && mv -T "$state/$1.new" "$state/$1"; }

# Resolve a payload into $work/spec.json; fail without touching anything.
resolve() {
  jq -e '(.surface and .primary and .text) or ((.name // "") != "")' "$1" > /dev/null \
    || die "not a palette (it needs surface, primary and text, or a theme name)"
  theme-engine resolve "$themes" "$1" "$targets" > "$work/spec.json" || die "could not resolve the theme; nothing was changed"
  theme-engine check "$targets" "$work/spec.json"
}

# The generation for $work/spec.json: its folder name, rendered into gen/ unless it is there already.
generation() {
  hash=$( { jq -cS . "$work/spec.json"; cat "$targets"; } | sha256sum | cut -c1-16)
  mkdir -p "$state/gen"
  if [ -d "$state/gen/$hash" ]; then
    note "generation $hash is rendered already, reusing it"
  else
    rm -rf "$state/gen/$hash.tmp"
    if ! theme-engine render "$targets" "$work/spec.json" "$state/gen/$hash.tmp"; then
      rm -rf "$state/gen/$hash.tmp"
      die "rendering failed; nothing was changed"
    fi
    cp "$work/spec.json" "$state/gen/$hash.tmp/spec.json"
    mv -T "$state/gen/$hash.tmp" "$state/gen/$hash"
  fi
  touch "$state/gen/$hash"   # last used, for gc
  echo "$state/gen/$hash"
}

# Make $1 (a generation folder) the current one: previous <- current, current <- $1, copy targets, reload.
activate() {
  if [ -e "$state/current" ] && [ "$(readlink -f "$state/current")" != "$(readlink -f "$1")" ]; then
    point previous "$(readlink "$state/current")"
  fi
  point current "$1"
  # targets an app reads where a link won't do (another user, a watcher on the file itself): a copy
  jq -c '.[] | select(.mode == "copy")' "$targets" | while read -r t; do
    prep=$(jq -r .prepare <<< "$t")
    [ -z "$prep" ] || [ -n "${THEME_NO_RELOAD:-}" ] || sh -c "$prep" > /dev/null 2>&1 || true
    dest=$(where "$(jq -r .path <<< "$t")")
    mkdir -p "$(dirname "$dest")"
    cp "$state/current/$(jq -r .file <<< "$t")" "$dest.tmp"
    mv -f "$dest.tmp" "$dest"
  done
  reload
  gc
}

# Keep current, previous and the $keep most recently used others.
gc() {
  [ -d "$state/gen" ] || return 0
  cur=$(basename "$(readlink -f "$state/current" 2> /dev/null)" 2> /dev/null || true)
  prev=$(basename "$(readlink -f "$state/previous" 2> /dev/null)" 2> /dev/null || true)
  find "$state/gen" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' | sort -rn | cut -d' ' -f2 \
    | { grep -vx -e "$cur" -e "$prev" || true; } | tail -n +$((keep + 1)) \
    | while read -r g; do rm -rf "${state:?}/gen/${g:?}"; done
}

payload_of() { jq -n --arg n "$1" '{name: $n}' > "$work/payload.json"; }
switch() { resolve "$1" && g=$(generation) && activate "$g"; }

case ${1:-} in
  set)
    [ -n "${2:-}" ] || die "usage: theme set <theme> | theme set - (a palette on stdin)"
    if [ "$2" = - ]; then cat > "$work/payload.json"
    else
      exists "$2" || die "no theme $2 (theme list)"
      # the island decides while it runs: it takes a preset and hands its palette back (theme apply)
      if is_preset "$2" && island "$2"; then exit 0; fi
      is_preset "$2" || note "the island can't take \"$2\" yet, so its own colours stay as they are"
      payload_of "$2"
    fi
    switch "$work/payload.json" ;;
  apply)
    [ -n "${2:-}" ] || die "usage: theme apply <palette file> | theme apply -"
    if [ "$2" = - ]; then cat > "$work/payload.json"; else cp "$2" "$work/payload.json"; fi
    switch "$work/payload.json" ;;
  back)
    [ -e "$state/previous" ] || die "no previous theme"
    was=$(readlink "$state/current")
    point current "$(readlink "$state/previous")"
    point previous "$was"
    activate "$(readlink "$state/current")" ;;
  reset)   # back to the build's default generation
    island "$THEME_DEFAULT_NAME" || true
    mkdir -p "$state"
    if [ -d /run/current-system/sw/share/theme/default ]; then activate /run/current-system/sw/share/theme/default
    else activate "$THEME_DEFAULT"; fi ;;
  gc) gc ;;
  show)
    [ -n "${2:-}" ] || die "usage: theme show <theme>"
    exists "$2" || die "no theme $2 (theme list)"
    payload_of "$2"
    theme-engine resolve "$themes" "$work/payload.json" "$targets" | jq '{name, label, chain, palette, tweaks}' ;;
  slots)
    if [ -n "${2:-}" ]; then jq -r --arg n "$2" '.[] | select(.name == $n) | .slots | to_entries[] | "\(.key) (\(.value))"' "$targets"
    else jq -r '.[] | "\(.name): \(.slots | keys_unsorted | join(" "))"' "$targets"; fi ;;
  validate)
    names=${2:-$(jq -r 'keys[] | select(startswith("_") | not)' "$themes")}
    for n in $names; do
      exists "$n" || die "no theme $n"
      payload_of "$n"
      resolve "$work/payload.json"
      theme-engine render "$targets" "$work/spec.json" "$work/check-$n" || die "$n: rendering failed"
      echo "$n: ok"
    done ;;
  get) cat "$state/current/spec.json" 2> /dev/null || cat "$THEME_DEFAULT/spec.json" ;;
  list)
    if [ "${2:-}" = --json ]; then
      jq '[to_entries[] | select(.key | startswith("_") | not)
           | {name: .key, label: (.value.label // .key), extends: (.value.extends // null),
              source: (if .value.user then "user" else "preset" end)}]' "$themes"
    else jq -r 'to_entries[] | select(.key | startswith("_") | not) | .key + (if .value.user then " (yours)" else "" end)' "$themes"; fi ;;
  new)
    [ -n "${2:-}" ] || die "usage: theme new <name> [--from <theme>]"
    [[ $2 =~ ^[a-z0-9][a-z0-9_-]*$ ]] || die "a theme name is lowercase letters, digits, - and _"
    base=$THEME_DEFAULT_NAME
    if [ "${3:-}" = --from ]; then base=${4:?theme new <name> --from <theme>}; fi
    exists "$base" || die "no theme $base (theme list)"
    [ ! -e "$userdir/$2.json" ] || die "$userdir/$2.json exists already (theme edit $2)"
    mkdir -p "$userdir"
    jq -n --arg n "$2" --arg b "$base" '{label: $n, extends: $b, palette: {}, apps: {}}' > "$userdir/$2.json"
    echo "$userdir/$2.json: extends $base. Tune it (docs/theming.md), then: theme set $2" ;;
  edit)
    [ -n "${2:-}" ] || die "usage: theme edit <name>"
    [ -e "$userdir/$2.json" ] || die "no theme of yours called $2 (theme new $2)"
    "${EDITOR:-nvim}" "$userdir/$2.json"
    exec "$0" validate "$2" ;;
  *) die "usage: theme set <theme>|-, apply <file>|-, back, reset, show <theme>, slots [<target>], validate [<theme>], list [--json], new <name> [--from <theme>], edit <name>, get, gc" ;;
esac
