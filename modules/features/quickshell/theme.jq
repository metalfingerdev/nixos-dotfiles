import "colour" as c;
# The island's look under a theme: merged into ~/.config/island/settings.json by the target's reload, which
# the island watches. Every key always written (today's look by default), so a switch never leaves the last
# theme's shape behind. Colours aren't here: the island takes the palette itself.
def s($k; $d): c::slot($tweaks; $k; $d);
{ island: { style: s("style"; "pill"), roundness: s("roundness"; 1), opacity: s("opacity"; 0),
            surfaceAlpha: s("surfaceAlpha"; 1), shadow: s("shadow"; 0),
            font: s("font"; "Inter"), mono: s("mono"; "JetBrains Mono") },
  glass: { liquid: (s("liquidGlass"; "on") == "on"), preset: s("glassPreset"; "pomme"),
           windowBlur: s("windowBlur"; 0.2), islandBlur: s("islandBlur"; 0),
           activeOpacity: s("activeOpacity"; 0.9), inactiveOpacity: s("inactiveOpacity"; 0.9) } }
