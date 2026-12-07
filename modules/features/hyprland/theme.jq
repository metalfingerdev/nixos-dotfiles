import "colour" as c;
# Hyprland's share of a theme (docs/theming-contract.md §3, §4): border colours from the palette (slots
# active_border, inactive_border); corners, gaps, border, shadow, cursor and motion from the tokens; the
# windows' and the island's materials (opacity, Hyprland's blur, liquid glass). The geometry is overridable
# for Hyprland alone by its slots. Loaded by the hypr repo's hyprland.lua after modules/, so it wins over
# that repo's stock base; a reload re-runs the whole config, so nothing of the last theme stays.
def byte: [., 0, 0] | c::tohex | .[1:3];
def t($k; $d): $tweaks[$k] // $d;
def num: if . == (. | floor) then tostring else (. * 1000 | round / 1000 | tostring) end;
# a blur amount (0..1) for Hyprland (size x passes) and for liquid glass (its strength and iterations)
def hyprblur: { size: (. * 16 | round), passes: ([1, (1 + . * 3 | round)] | max) };
def glassblur: { strength: (. * 4 * 100 | round / 100), iterations: ([1, (1 + . * 4 | round)] | max) };
def glasstint($m): "0x\($m.tint | c::bare)\($m.tintAlpha * 255 | round | byte)";
# a material's own glass settings as Lua fields: numbers and switches as they are, colours as 0xRRGGBBAA
def glassfields($m): $m.glass | to_entries | map(", \(.key) = \(.value | if type == "string" then "0x" + .[1:7] + (.[7:9] | if . == "" then "ff" else . end) else tostring end)") | join("");
$tokens as $k | $k.surfaces as $s
| t("shadow_alpha"; $k.shadow.alpha) as $alpha
# Hyprland's plain blur is one for the desktop: the windows' material's, else the island's if it is `blur`
| (if ($s.windows.kind | IN("blur", "liquid")) then $s.windows.blur elif $s.island.kind == "blur" then $s.island.blur else 0 end) as $blur
| ($blur | hyprblur) as $hb
| ($s.windows.kind == "liquid" or $s.windowsInactive.kind == "liquid") as $glassWindows
| ($s.island.kind == "liquid") as $glassIsland
| ($k.motion.speed / 100) as $sp
| (if $k.motion.style == "slide" then "slide" elif $k.motion.style == "popin" then "popin 92%" else "popin 100%" end) as $winStyle
| "-- the theme's look (nixos-dotfiles' theme: docs/theming-contract.md)
hl.config({
    general = {
        gaps_in = \(t("gaps_in"; $k.space.gapIn)), gaps_out = \(t("gaps_out"; $k.space.gapOut)), border_size = \(t("border_size"; $k.space.border)),
        col = {
            active_border   = { colors = { \"rgb(\(c::slot($tweaks; "active_border"; .primary) | c::bare))\" }, angle = 90 },
            inactive_border = { colors = { \"rgb(\(c::slot($tweaks; "inactive_border"; .outline) | c::bare))\" }, angle = 90 },
        },
    },
    decoration = {
        rounding = \(t("rounding"; $k.shape.radius)), rounding_power = \($k.shape.roundingPower),
        -- the windows' material: \($s.windows.name) (\($s.windows.kind)), inactive \($s.windowsInactive.name) (\($s.windowsInactive.kind))
        active_opacity = \($s.windows.opacity | num), inactive_opacity = \($s.windowsInactive.opacity | num),
        blur = { enabled = \($blur > 0), size = \($hb.size), passes = \($hb.passes) },
        shadow = {
            range = \(t("shadow_range"; $k.shadow.range)), render_power = \(t("shadow_power"; $k.shadow.power)),
            offset = { \($k.shadow.offset[0]), \($k.shadow.offset[1]) },
            color = 0x\($alpha * 255 | round | byte)000000, color_inactive = 0x\($alpha * 127 | round | byte)000000,
        },
    },
})

-- motion: one curve, durations from the theme's speed (Hyprland counts tenths of a second); the island
-- reads the windows' curve and speed from here
hl.curve(\"Theme\", { type = \"bezier\", points = { {\($k.motion.curve[0]), \($k.motion.curve[1])}, {\($k.motion.curve[2]), \($k.motion.curve[3])} } })
hl.animation({ leaf = \"windows\",       enabled = true, speed = \($sp | num),          bezier = \"Theme\" })
hl.animation({ leaf = \"windowsIn\",     enabled = true, speed = \($sp | num),          bezier = \"Theme\", style = \"\($winStyle)\" })
hl.animation({ leaf = \"windowsOut\",    enabled = true, speed = \($sp * 0.6 | num),    bezier = \"Theme\", style = \"\($winStyle)\" })
hl.animation({ leaf = \"border\",        enabled = true, speed = \($sp * 1.15 | num),   bezier = \"Theme\" })
hl.animation({ leaf = \"fade\",          enabled = true, speed = \($sp * 0.7 | num),    bezier = \"Theme\" })
hl.animation({ leaf = \"layers\",        enabled = true, speed = \($sp * 0.85 | num),   bezier = \"Theme\" })
hl.animation({ leaf = \"workspaces\",    enabled = true, speed = \($sp | num),          bezier = \"Theme\", style = \"slide\" })

-- the cursor from Hyprland's first frame: the session starts with the build's default in its environment
hl.env(\"XCURSOR_THEME\", \"\($k.cursor.theme)\"); hl.env(\"HYPRCURSOR_THEME\", \"\($k.cursor.theme)\")
hl.env(\"XCURSOR_SIZE\", \"\($k.cursor.size)\"); hl.env(\"HYPRCURSOR_SIZE\", \"\($k.cursor.size)\")

-- liquid glass (hyprglass, while it's loaded): on the windows when their material is liquid, on the island's
-- layer when its is; presets of the theme's on top of the material's own look
if hl.plugin.hyprglass then
    local hg = hl.plugin.hyprglass
    hg.preset(\"theme_windows\", { inherits = \"\(($s.windows | if .kind == "liquid" then .preset else "pomme" end))\", blur_strength = \($s.windows.blur | glassblur | .strength), blur_iterations = \($s.windows.blur | glassblur | .iterations)\(if $s.windows.tintAlpha > 0 then ", tint_color = \(glasstint($s.windows))" else "" end)\(glassfields($s.windows)) })
    hg.preset(\"theme_island\", { inherits = \"\(($s.island | if .kind == "liquid" then .preset else "pomme" end))\", blur_strength = \($s.island.blur | glassblur | .strength), blur_iterations = \($s.island.blur | glassblur | .iterations), tint_color = \(glasstint($s.island))\(glassfields($s.island)) })
    hg.config({ enabled = \($glassWindows), default_preset = \"theme_windows\", default_theme = \"\(if .dark then "dark" else "light" end)\", layers = { enabled = \($glassIsland) } })
    hg.layer(\"glass:island\", \(if $glassIsland then "{ preset = \"theme_island\", mask_mode = \"contour\", mask_threshold = 0.01 }" else "{ exclude = true }" end))
end"
