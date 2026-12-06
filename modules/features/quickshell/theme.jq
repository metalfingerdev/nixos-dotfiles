import "colour" as c;
# The island's look under a theme: only what the theme sets, as the island's settings keys (values) and the
# slot each came from (slots), so a change made in the island goes back as that theme's tweak. What the theme
# leaves alone stays the person's own setting (settings.json). Colours aren't here: the island reads the palette.
{ "island.style": "style", "island.roundness": "roundness", "island.opacity": "opacity",
  "island.surfaceAlpha": "surfaceAlpha", "island.shadow": "shadow", "island.font": "font", "island.mono": "mono",
  "glass.liquid": "liquidGlass", "glass.preset": "glassPreset", "glass.windowBlur": "windowBlur",
  "glass.islandBlur": "islandBlur", "glass.activeOpacity": "activeOpacity", "glass.inactiveOpacity": "inactiveOpacity" } as $keys
| [$keys | to_entries[] | select($tweaks[.value] != null)] as $set
| { values: ($set | map({(.key): (if .value == "liquidGlass" then $tweaks[.value] == "on" else $tweaks[.value] end)}) | add // {}),
    slots: ($set | map({(.key): "island.\(.value)"}) | add // {}) }
