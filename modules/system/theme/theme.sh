# theme: the run-time engine for producers and people (docs/adr/0002, 0003). Set by theming.nix:
# THEME_TARGETS (targets.json), THEME_THEMES (themes.json), THEME_DEFAULT (the baked default generation),
# THEME_DEFAULT_NAME, THEME_KEEP (generations kept besides current and previous). For tests: THEME_STATE
# (the state folder), THEME_TARGETS and THEME_THEMES (other lists), THEME_USER_DIR (user themes),
# THEME_TWEAKS (tweak files), THEME_NO_RELOAD (no prepare or reload: no live app touched).
#
# A switch renders every target into one generation, gen/<hash>, and only then points `current` at it
# (atomically, the old one kept as `previous`): a theme that fails to render changes nothing.

state=${THEME_STATE:-${XDG_STATE_HOME:-$HOME/.local/state}/theme}
targets=$THEME_TARGETS
# a person's own themes: their data, so ~/.local/share, not ~/.config (docs/adr/0001)
userdir=${THEME_USER_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/theme/themes}
# what a person changed of a theme (in the island, or theme tweak): tweaks/<theme>.json, laid over it
tweakdir=${THEME_TWEAKS:-${XDG_DATA_HOME:-$HOME/.local/share}/theme/tweaks}
keep=${THEME_KEEP:-5}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# one theme command at a time: the island may send a tweak while another switch runs (a wallpaper, then
# the colours it brings), and tweaks are read, merged and written back
mkdir -p "$state"
exec 9> "$state/.lock"
flock 9

# The themes, in three layers, the last wins: the themes repo and theme.themes in Nix (both in
# $THEME_THEMES); a person's own themes, <name>.json in $userdir, a whole theme each, shadowing a shipped one
# of the same name (marked `user` for theme list); a tweak file per theme, laid over it (marked `tweaked`).
themes=$work/themes.json
load_themes() {
  cp --no-preserve=mode "$THEME_THEMES" "$themes"   # the store's is read-only, and this is written again
  for f in "$userdir"/*.json; do
    [ -e "$f" ] || continue
    n=$(basename "$f" .json)
    jq -e 'type == "object"' "$f" > /dev/null 2>&1 || { echo "theme: $f is not a JSON object, skipped" >&2; continue; }
    jq --arg n "$n" --slurpfile u "$f" '.[$n] = ($u[0] + {user: true})' "$themes" > "$themes.new" && mv "$themes.new" "$themes"
  done
  cp "$themes" "$work/own.json"   # before the tweaks: each theme's own roles, for theme list --json
  for f in "$tweakdir"/*.json; do
    [ -e "$f" ] || continue
    n=$(basename "$f" .json)
    jq -e 'type == "object"' "$f" > /dev/null 2>&1 || { echo "theme: $f is not a JSON object, skipped" >&2; continue; }
    jq --arg n "$n" --slurpfile t "$f" 'if .[$n] then .[$n] = (.[$n] * $t[0] + {tweaked: true}) else . end' "$themes" > "$themes.new" \
      && mv "$themes.new" "$themes"
  done
}
load_themes

where() { case $1 in \~/*) echo "$HOME/${1#\~/}" ;; *) echo "$1" ;; esac; }
die() { echo "theme: $*" >&2; exit 1; }
note() { echo "theme: $*" >&2; }
exists() { jq -e --arg n "$1" '.[$n] != null' "$themes" > /dev/null; }
# Reload each target whose file changed since $1 (the generation switched from; none: all), or that asks
# to always (it reads more than its file). Each reload runs whole (it may span lines), and how it went is
# kept in status.json (theme status); a failure also goes to the journal (journalctl -t theme).
reload() {
  was=$1
  jq -n --arg n "$(jq -r '.name // ""' "$state/current/spec.json" 2> /dev/null)" '{name: $n, at: (now | todate), targets: []}' > "$work/status.json"
  jq -c '.[] | select(.reload != "" or .mode == "copy")' "$targets" | while read -r t; do
    name=$(jq -r .name <<< "$t") file=$(jq -r .file <<< "$t")
    if [ "$(jq -r .reload <<< "$t")" = "" ]; then   # copied (activate), nothing to reload
      changed=true; [ -n "$was" ] && cmp -s "$was/$file" "$state/current/$file" && changed=false
      jq --arg n "$name" --argjson c "$changed" '.targets += [{name: $n, copied: $c, reloaded: false, ok: true}]' "$work/status.json" > "$work/s.new" && mv "$work/s.new" "$work/status.json"
      continue
    fi
    if [ "$(jq -r '.always // false' <<< "$t")" != true ] && [ -n "$was" ] && cmp -s "$was/$file" "$state/current/$file"; then
      jq --arg n "$name" '.targets += [{name: $n, reloaded: false, ok: true}]' "$work/status.json" > "$work/s.new" && mv "$work/s.new" "$work/status.json"
      continue
    fi
    ok=true err=""
    if [ -n "${THEME_NO_RELOAD:-}" ]; then ok=skipped
    elif ! err=$(sh -c "$(jq -r .reload <<< "$t")" 2>&1 > /dev/null 9>&-); then
      ok=false
      printf '%s reload failed: %s\n' "$name" "$(tail -c 300 <<< "$err")" | systemd-cat -t theme -p warning 2> /dev/null || true
      note "$name didn't reload (theme status)"
    fi
    jq --arg n "$name" --arg ok "$ok" --arg e "$(tail -c 300 <<< "$err")" \
      '.targets += [{name: $n, reloaded: ($ok != "skipped"), ok: ($ok != "false")} + (if $ok == "false" then {error: $e} else {} end)]' \
      "$work/status.json" > "$work/s.new" && mv "$work/s.new" "$work/status.json"
  done
  mv "$work/status.json" "$state/status.json"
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
    echo "$build" > "$state/gen/$hash/build"
  else
    rm -rf "$state/gen/$hash.tmp"
    if ! theme-engine render "$targets" "$work/spec.json" "$state/gen/$hash.tmp"; then
      rm -rf "$state/gen/$hash.tmp"
      die "rendering failed; nothing was changed"
    fi
    cp "$work/spec.json" "$state/gen/$hash.tmp/spec.json"
    echo "$build" > "$state/gen/$hash.tmp/build"   # which build rendered it (theme refresh)
    mv -T "$state/gen/$hash.tmp" "$state/gen/$hash"
  fi
  touch "$state/gen/$hash"   # last used, for gc
  echo "$state/gen/$hash"
}

# Make $1 (a generation folder) the current one: previous <- current, current <- $1, copy targets, reload
# what changed since $2 (default: the current one before).
activate() {
  was=${2:-$(readlink -f "$state/current" 2> /dev/null || true)}
  if [ -e "$state/current" ] && [ "$(readlink -f "$state/current")" != "$(readlink -f "$1")" ]; then
    point previous "$(readlink "$state/current")"
  fi
  point current "$1"
  # targets an app reads where a link won't do (another user, a watcher on the file itself): a copy
  jq -c '.[] | select(.mode == "copy")' "$targets" | while read -r t; do
    dest=$(where "$(jq -r .path <<< "$t")")
    ! cmp -s "$state/current/$(jq -r .file <<< "$t")" "$dest" || continue   # already this
    prep=$(jq -r .prepare <<< "$t")
    [ -z "$prep" ] || [ -n "${THEME_NO_RELOAD:-}" ] || sh -c "$prep" > /dev/null 2>&1 9>&- || true
    mkdir -p "$(dirname "$dest")"
    cp "$state/current/$(jq -r .file <<< "$t")" "$dest.tmp"
    mv -f "$dest.tmp" "$dest"
  done
  reload "$was"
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

current_name() {
  n=$(jq -r '.name // ""' "$state/current/spec.json" 2> /dev/null || true)
  [ -n "$n" ] || die "the current theme has no name (it came from theme apply): theme set <theme> first"
  echo "$n"
}
# the build a generation comes from: its target list and themes (both store paths, so a rebuild that changes
# either changes this)
build="$THEME_TARGETS $THEME_THEMES"
payload_of() { jq -n --arg n "$1" '{name: $n}' > "$work/payload.json"; }
switch() { resolve "$1" && g=$(generation) && activate "$g"; }

case ${1:-} in
  set)
    [ -n "${2:-}" ] || die "usage: theme set <theme> | theme set - (a palette on stdin)"
    if [ "$2" = - ]; then cat > "$work/payload.json"
    else
      exists "$2" || die "no theme $2 (theme list)"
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
    activate "$(readlink "$state/current")" "$was" ;;
  reset)   # back to the build's default generation
    mkdir -p "$state"
    if [ -d /run/current-system/sw/share/theme/default ]; then activate /run/current-system/sw/share/theme/default
    else activate "$THEME_DEFAULT"; fi ;;
  tweak)
    # theme tweak '<json>' | - : merged into the current theme's tweak file (null removes a key), then
    # applied; theme tweak --clear [<theme>]: that theme's tweaks gone
    if [ "${2:-}" = --clear ]; then
      n=${3:-$(current_name)}
      rm -f "$tweakdir/$n.json"
      load_themes
      [ "$n" != "$(current_name)" ] || { payload_of "$n"; switch "$work/payload.json"; }
      exit 0
    fi
    [ -n "${2:-}" ] || die "usage: theme tweak '<json>' | theme tweak - | theme tweak --clear [<theme>]"
    if [ "$2" = - ]; then cat > "$work/tweak.json"; else printf '%s' "$2" > "$work/tweak.json"; fi
    jq -e 'type == "object"' "$work/tweak.json" > /dev/null 2>&1 || die "a tweak is a JSON object, like {\"apps\": {\"kitty\": {\"background_opacity\": 0.8}}}"
    n=$(current_name)
    mkdir -p "$tweakdir"
    [ -e "$tweakdir/$n.json" ] || echo '{}' > "$tweakdir/$n.json"
    jq --slurpfile t "$work/tweak.json" '
      def m($b): reduce ($b | to_entries[]) as $e (.;
        if $e.value == null then del(.[$e.key])
        elif ($e.value | type) == "object" and (.[$e.key] | type) == "object" then .[$e.key] |= m($e.value)
        else .[$e.key] = $e.value end);
      m($t[0]) | walk(if type == "object" then with_entries(select(.value != {})) else . end)' \
      "$tweakdir/$n.json" > "$work/merged.json"
    # checked before it is kept: a tweak that breaks the theme is refused, the file left as it was
    cp "$tweakdir/$n.json" "$work/old.json"
    mv "$work/merged.json" "$tweakdir/$n.json"
    [ "$(jq -c . "$tweakdir/$n.json")" != '{}' ] || rm "$tweakdir/$n.json"   # nothing left: no file
    load_themes
    payload_of "$n"
    ( resolve "$work/payload.json" ) || { mv "$work/old.json" "$tweakdir/$n.json"; exit 1; }
    g=$(generation) && activate "$g" ;;
  export)
    # a theme's tweaks as Nix, for theme.themes in your user module (they become part of the build)
    n=${2:-$(current_name)}
    [ -e "$tweakdir/$n.json" ] || die "no tweaks of $n"
    jq -r --arg n "$n" '
      def key: if test("^[a-zA-Z_][a-zA-Z0-9_-]*$") then . else tojson end;
      def nix: if type == "object" then "{ " + (to_entries | map("\(.key | key) = \(.value | nix);") | join(" ")) + " }"
        elif type == "array" then "[ " + (map(nix) | join(" ")) + " ]"
        elif type == "string" then tojson else tostring end;
      "theme.themes.\($n | key) = \(nix);"' "$tweakdir/$n.json" ;;
  refresh)
    # at login (theme-refresh.service): render the current theme again if the build changed since it was
    # rendered, so a rebuild never leaves the desktop on an old rendering. The build's own default is current.
    cur=$(readlink -f "$state/current" 2> /dev/null) || exit 0
    case $cur in /nix/store/*) exit 0 ;; esac
    [ "$(cat "$cur/build" 2> /dev/null)" != "$build" ] || exit 0
    n=$(jq -r '.name // ""' "$cur/spec.json")
    if [ -n "$n" ] && exists "$n"; then payload_of "$n"
    else jq '.palette + {source: .source}' "$cur/spec.json" > "$work/payload.json"; fi
    note "the build changed since this theme was rendered: rendering it again"
    switch "$work/payload.json" ;;
  gc) gc ;;
  status)
    [ -e "$state/status.json" ] || die "no switch yet"
    if [ "${2:-}" = --json ]; then cat "$state/status.json"
    else jq -r '"\(.name) at \(.at)", (.targets[] | "  \(.name): \(if .ok | not then "FAILED: \(.error)" elif .reloaded then "reloaded" elif .copied then "copied" else "unchanged" end)")' "$state/status.json"; fi ;;
  show)
    [ -n "${2:-}" ] || die "usage: theme show <theme>"
    exists "$2" || die "no theme $2 (theme list)"
    payload_of "$2"
    theme-engine resolve "$themes" "$work/payload.json" "$targets" | jq '{name, label, chain, palette, tokens, tweaks}' ;;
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
      # roles: the theme's own (its chain's first, before any tweak), what the island recolours from
      jq --slurpfile own "$work/own.json" '
        def roles($n; $d): if $d > 8 then null else ($own[0][$n] // {}) as $t
          | ($t.roles // (if $t.extends then roles($t.extends; $d + 1) else null end)) end;
        # variantOf: the look a theme is the other side of (light or dark); pair: that other side, either way
        . as $all
        | [to_entries[] | select(.key | startswith("_") | not)
         | .key as $n
         | {name: .key, label: (.value.label // .key), extends: (.value.extends // null),
            source: (if .value.user then "user" else "preset" end), tweaked: (.value.tweaked // false),
            variantOf: (.value.variantOf // null),
            pair: (.value.variantOf // ([$all | to_entries[] | select(.value.variantOf == $n) | .key] | first)),
            roles: roles(.key; 0)}]' "$themes"
    else jq -r 'to_entries[] | select(.key | startswith("_") | not) | .key + (if .value.user then " (yours)" else "" end) + (if .value.tweaked then " (tweaked)" else "" end)' "$themes"; fi ;;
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
  *) die "usage: theme set <theme>|-, apply <file>|-, back, reset, show <theme>, slots [<target>], validate [<theme>], list [--json], new <name> [--from <theme>], edit <name>, tweak <json>|-|--clear [<theme>], export [<theme>], status [--json], refresh, get, gc" ;;
esac
