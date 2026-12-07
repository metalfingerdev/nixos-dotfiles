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

# Tokens (docs/theming-contract.md §2, §3): each one's kind, checked here so a filter can trust them.
def token_kinds: {
  "type.ui": "text", "type.mono": "text", "type.serif": "text",
  "type.uiSize": "number", "type.monoSize": "number", "type.terminalSize": "number",
  "cursor.theme": "text", "cursor.size": "number", "icons": "text", "gtk": "text",
  "shape.radius": "number", "shape.roundingPower": "number",
  "space.gapIn": "number", "space.gapOut": "number", "space.border": "number",
  "shadow.range": "number", "shadow.power": "number", "shadow.alpha": "number", "shadow.offset": "pair",
  "motion.curve": "curve", "motion.speed": "number", "motion.style": "text",
  "pictures.wallpaper": "text", "pictures.avatar": "text", "pictures.logo": "text" };
# the material kinds each surface can draw, best first; a kind it can't is stepped down to the next it can
def surface_kinds: {
  windows: ["liquid", "blur", "translucent", "solid"], windowsInactive: ["liquid", "blur", "translucent", "solid"],
  island: ["liquid", "blur", "translucent", "solid"], cards: ["translucent", "solid"],
  terminal: ["blur", "translucent", "solid"], lock: ["blur", "translucent", "solid"], greeter: ["blur", "translucent", "solid"] };
def kind_order: ["liquid", "blur", "translucent", "solid"];
def checked($kind; $where):
  if $kind == "number" then (if type == "number" then . else error("\($where): \(tojson) is not a number") end)
  elif $kind == "text" then (if type == "string" then . else error("\($where): \(tojson) is not text") end)
  elif $kind == "pair" then (if type == "array" and length == 2 and all(.[]; type == "number") then . else error("\($where): \(tojson) is not [x, y]") end)
  elif $kind == "curve" then (if type == "array" and length == 4 and all(.[]; type == "number") then . else error("\($where): \(tojson) is not [x1, y1, x2, y2]") end)
  else . end;
def material($m; $palette; $where):
  ($m.kind // error("\($where): no kind (solid, translucent, blur or liquid)")) as $k
  | if (kind_order | index($k)) == null then error("\($where).kind: \($k | tojson) is not solid, translucent, blur or liquid") else . end
  | { kind: $k,
      opacity: (if $k == "solid" then 1 else ($m.opacity // 1 | checked("number"; "\($where).opacity")) end),
      blur: ($m.blur // 0 | checked("number"; "\($where).blur")),
      tint: (($m.tint // "@surface") | value($palette; "\($where).tint")),
      tintAlpha: ($m.tintAlpha // 0 | checked("number"; "\($where).tintAlpha")),
      preset: ($m.preset // "pomme" | checked("text"; "\($where).preset")),
      # liquid glass's own fine-tuning (hyprglass's settings: refraction, edge glow, highlight...), each a
      # number, a switch or a colour; handed to the material's glass preset as it is
      glass: ($m.glass // {} | if type != "object" then error("\($where).glass: \(tojson) is not a table")
        else with_entries(.value |= (if type == "number" or type == "boolean" or (type == "string" and test("^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$")) then .
          else error("\($where).glass: \(tojson) is not a number, a switch or a #colour") end)) end) };
# A theme's tokens, every one present and of its kind, materials completed, each surface the material it gets
def tokens($t; $palette; $where):
  reduce (token_kinds | to_entries[]) as $e ($t;
    ($e.key | split(".")) as $path
    | (getpath($path) // error("\($where): tokens.\($e.key) is missing (docs/theming-contract.md)")) as $v
    | setpath($path; $v | checked($e.value; "\($where): tokens.\($e.key)")))
  | .pictures.lock //= .pictures.wallpaper | .pictures.greeter //= .pictures.wallpaper
  | (.materials // error("\($where): tokens.materials is missing")) as $ms
  | .materials = ($ms | with_entries(.key as $n | .value |= material(.; $palette; "\($where): tokens.materials.\($n)")))
  | .materials as $done
  | .surfaces = (surface_kinds | with_entries(.key as $s | .value as $can
      | (($t.surfaces // {})[$s] // error("\($where): tokens.surfaces.\($s) is missing")) as $name
      | ($done[$name] // error("\($where): tokens.surfaces.\($s): no material \($name | tojson)")) as $m
      | .value = ($m + { name: $name,
          kind: ([kind_order[(kind_order | index($m.kind)):][] | select(. as $k | $can | index($k))] | first) })));

def resolve($themes; $payload): resolve($themes; $payload; {}; "");
def resolve($themes; $payload; $types; $default):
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
     else ([$ch[] | $themes[.].roles // empty] | last
           // error("theme \($asked): no palette: it must extend a preset, or a producer must send one")) end) as $base
  | reduce ($ch[] as $t | $themes[$t].palette // {} | to_entries[] | . + {theme: $t}) as $o ($base;
      . as $p | .[$o.key] = ($o.value | value($p; "theme \($o.theme): palette.\($o.key)")))
  | . as $palette
  # a null drops what the theme it extends set: one slot, or an app's every exception (a light partner
  # of a look with a dark terminal drops its colours)
  | (reduce ($ch[] | $themes[.].apps // {}) as $a ({}; . * $a)
     | with_entries(select(.value != null) | .value |= with_entries(select(.value != null)))) as $apps
  # tokens base to leaf; a palette sent without a theme takes the default theme's
  | ([$ch[] | $themes[.].tokens // empty]
     | if length > 0 then . elif $default != "" and $themes[$default] then [chain($themes; $default)[] | $themes[.].tokens // empty] else [] end
     | reduce .[] as $t ({}; . * $t)) as $rawTokens
  | tokens($rawTokens; $palette; "theme \($n // $default)") as $tokens
  | { name: $asked,
      label: ([$ch[] | $themes[.].label // empty] | last // $asked),
      source: ($payload.source // ([$ch[] | $themes[.].source // empty] | last) // (if $asked != "" then "preset" else "custom" end)),
      chain: $ch,
      palette: $palette,
      tokens: $tokens,
      tweaks: ($apps | with_entries(.key as $app | .value |= with_entries(.key as $slot
        | .value |= typed($types[$app][$slot]; $palette; "theme \($n): apps.\($app).\($slot)")))) };

# slot types per target, from the target list when one is given
(if $ARGS.named.targets then ($ARGS.named.targets[0] | map({(.name): (.slots // {})}) | add // {}) else {} end) as $types
| resolve($themes[0]; $payload[0]; $types; ($ARGS.named.default // ""))
