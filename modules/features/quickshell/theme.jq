import "colour" as c;
# The island's look (docs/theming-contract.md §3, §4), derived from the tokens: its corners from the radius,
# its fonts, and the materials of the island, its cards and the windows (the island still hands the windows'
# to Hyprland until the hypr repo is rebuilt on the contract). As the island's settings keys (values) and the
# slot each comes from (slots): a change made in the island goes back as that slot, the island's exception.
# The island's shape (pill or notch) is the person's, not the theme's.
$tokens.surfaces as $s
| (if $s.windows.kind == "liquid" then $s.windows elif $s.island.kind == "liquid" then $s.island else null end) as $liquid
| def op($m): if $m.kind == "liquid" then 0 else $m.opacity end;
  def blur($m): if ($m.kind == "liquid" or $m.kind == "blur") then $m.blur else 0 end;
  { "island.roundness": ["roundness", $tokens.shape.radius / 16],
    "island.opacity": ["opacity", op($s.island)],
    "island.surfaceAlpha": ["surfaceAlpha", $s.cards.opacity],
    "island.shadow": ["shadow", 0],
    "island.font": ["font", $tokens.type.ui],
    "island.mono": ["mono", $tokens.type.mono],
    "glass.liquid": ["liquidGlass", (if $liquid then "on" else "off" end)],
    "glass.preset": ["glassPreset", ($liquid.preset // "pomme")],
    "glass.windowBlur": ["windowBlur", blur($s.windows)],
    "glass.islandBlur": ["islandBlur", (if $s.island.kind == "liquid" then $s.island.blur else 0 end)],
    "glass.activeOpacity": ["activeOpacity", $s.windows.opacity],
    "glass.inactiveOpacity": ["inactiveOpacity", $s.windowsInactive.opacity] }
| { values: map_values(.[0] as $slot | ($tweaks[$slot] // .[1]) | if $slot == "liquidGlass" then . == "on" else . end),
    slots: map_values("island.\(.[0])") }
