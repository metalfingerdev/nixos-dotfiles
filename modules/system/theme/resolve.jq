# Theme resolution (docs/adr/0003), as a program, not a module: jq 1.8 fails to compile this when loaded
# with import or include from another file (an assertion in compile.c); run as -f it is fine.
# Run: jq -n -L jq --slurpfile themes themes.json --slurpfile payload payload.json -f resolve.jq
include "colour";
# Theme resolution (docs/adr/0003): a theme is a palette plus per-app tweaks, maybe extending another.
# $themes: { <name>: { label?, roles? (a preset's full palette), extends?, palette? (role overrides),
# apps? ({ <target>: { <slot>: value } }) } }. One implementation, for the build's validation and the
# `theme` command alike.

# A theme and its ancestors, base first; errors on a missing theme, a cycle or more than 8 levels.
def _chain($themes; $name; $n; $seen):
  if any($seen[]; . == $n) then error("theme \($name): extends goes round: \(($seen + [$n]) | join(" -> "))")
  elif ($seen | length) >= 8 then error("theme \($name): extends deeper than 8")
  elif $themes[$n] == null then error("theme \($name): extends \"\($n)\", which doesn't exist")
  else (if $themes[$n].extends then _chain($themes; $name; $themes[$n].extends; $seen + [$n]) else [] end) + [$n] end;
def chain($themes; $name): _chain($themes; $name; $name; []);

# What a producer sent ({dark, roles..., name?, source?}) resolved into { name, label, source, palette,
# tweaks: { <target>: { <slot>: "#hex" } } }. A named theme takes the producer's roles as its base when it
# sent any (the island may have adjusted contrast), else its preset's; then each theme's role overrides
# base to leaf; then every tweak against the final palette, merged leaf-wins. No name, or one no theme
# has: the `_generated` theme's tweaks, if there is one.
# One tweak, checked against its slot's kind ($kind: "colour", "number", "text", or null for an undeclared
# slot, which passes through unchecked; `theme-engine check` warns about it).
def typed($kind; $palette; $where):   # not $type: that would also define a filter `type`, hiding jq's
  if $kind == "number" then
    (if type == "number" then . elif type == "string" and (tonumber? // null) != null then tonumber
     else error("\($where): \(tojson) is not a number") end)
  elif $kind == "text" then
    (if type == "string" then . else error("\($where): \(tojson) is not text") end)
  elif $kind == "colour" then value($palette; $where)
  else . end;

def resolve($themes; $payload): resolve($themes; $payload; {});
def resolve($themes; $payload; $types):
  ($payload.name // "") as $asked
  | (if $asked != "" and $themes[$asked] != null then $asked
     elif $themes["_generated"] != null then "_generated" else null end) as $n
  | (if $n then chain($themes; $n) else [] end) as $ch
  # palette contract v1: the 14 roles, dark and label; anything else a producer sends is dropped here, so
  # it can't reach a filter (nvim writes every #hex field it gets)
  | ["label", "dark", "surface", "container", "high", "highest", "primary", "onPrimary", "secondary",
     "onSecondary", "text", "dim", "outline", "good", "warn", "bad"] as $keep
  | ($payload | with_entries(select(.key as $k | $keep | index($k)))) as $sent
  | (if $sent.surface then $sent
     else ([$ch[] | $themes[.].roles // empty] | first
           // error("theme \($asked): no palette: it must extend a preset, or a producer must send one")) end) as $base
  | reduce ($ch[] as $t | $themes[$t].palette // {} | to_entries[] | . + {theme: $t}) as $o ($base;
      . as $p | .[$o.key] = ($o.value | value($p; "theme \($o.theme): palette.\($o.key)")))
  | . as $palette
  | (reduce ($ch[] | $themes[.].apps // {}) as $a ({}; . * $a)) as $apps
  | { name: $asked,
      label: ([$ch[] | $themes[.].label // empty] | last // $asked),
      source: ($payload.source // ([$ch[] | $themes[.].source // empty] | last) // (if $asked != "" then "preset" else "custom" end)),
      chain: $ch,
      palette: $palette,
      tweaks: ($apps | with_entries(.key as $app | .value |= with_entries(.key as $slot
        | .value |= typed($types[$app][$slot]; $palette; "theme \($n): apps.\($app).\($slot)")))) };

# slot types per target, from the target list when one is given
(if $ARGS.named.targets then ($ARGS.named.targets[0] | map({(.name): (.slots // {})}) | add // {}) else {} end) as $types
| resolve($themes[0]; $payload[0]; $types)
