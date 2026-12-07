import "colour" as c;
# The island's look (docs/theming-contract.md §3, §4), derived from the tokens: its corners from the radius,
# its type from the fonts and the UI size, the materials of the island and its cards. As the island's
# settings keys (values) and where a change made in the island goes back (slots): the glass settings edit the
# theme's own materials (tokens.materials.<name>.<key>), so Hyprland and the island follow alike; the rest are
# the island's exceptions (island.<slot>). Its shape (pill or notch) is the person's, not the theme's.
$tokens.surfaces as $s
| (if $s.windows.kind == "liquid" then $s.windows elif $s.island.kind == "liquid" then $s.island else $s.windows end) as $glassy
| def op($m): if $m.kind == "liquid" then 0 else $m.opacity end;
  def blur($m): if ($m.kind == "liquid" or $m.kind == "blur") then $m.blur else 0 end;
  def mat($m; $k): "tokens.materials.\($m.name).\($k)";
  # [slot, value]: an island exception, its tweak (apps.island.<slot>) over the token's value
  { "island.roundness": ["island.roundness", $tokens.shape.radius / 16],
    "island.opacity": ["island.opacity", op($s.island)],
    "island.surfaceAlpha": ["island.surfaceAlpha", $s.cards.opacity],
    "island.shadow": ["island.shadow", 0],
    "island.font": ["island.font", $tokens.type.ui],
    "island.mono": ["island.mono", $tokens.type.mono],
    "island.typeScale": ["island.typeScale", $tokens.type.uiSize / 11],
  # the theme's materials, edited in place
    "glass.liquid": [mat($s.windows; "kind"), ($s.windows.kind == "liquid" or $s.island.kind == "liquid")],
    "glass.preset": [mat($glassy; "preset"), $glassy.preset],
    "glass.windowBlur": [mat($s.windows; "blur"), blur($s.windows)],
    "glass.islandBlur": [mat($s.island; "blur"), (if $s.island.kind == "liquid" then $s.island.blur else 0 end)],
    "glass.activeOpacity": [mat($s.windows; "opacity"), $s.windows.opacity],
    "glass.inactiveOpacity": [mat($s.windowsInactive; "opacity"), $s.windowsInactive.opacity] }
| { values: map_values(.[0] as $slot | if ($slot | startswith("island.")) then ($tweaks[$slot[7:]] // .[1]) else .[1] end),
    slots: map_values(.[0]) }
