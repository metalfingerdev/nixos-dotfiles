import "colour" as c;
# Hyprland's share of a theme (docs/theming-contract.md §4): border colours from the palette (slots
# active_border, inactive_border); corners, gaps, border, shadow and cursor from the tokens, each overridable
# for Hyprland alone by its slot. Loaded by the hypr repo's hyprland.lua after modules/, so it wins over that
# repo's base; a reload re-runs the whole config, so nothing of the last theme stays.
def byte: [., 0, 0] | c::tohex | .[1:3];
def t($k; $d): $tweaks[$k] // $d;
$tokens as $k
| t("shadow_alpha"; $k.shadow.alpha) as $alpha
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
        shadow = {
            range = \(t("shadow_range"; $k.shadow.range)), render_power = \(t("shadow_power"; $k.shadow.power)),
            offset = { \($k.shadow.offset[0]), \($k.shadow.offset[1]) },
            color = 0x\($alpha * 255 | round | byte)000000, color_inactive = 0x\($alpha * 127 | round | byte)000000,
        },
    },
})
-- the cursor from Hyprland's first frame: the session starts with the build's default in its environment
hl.env(\"XCURSOR_THEME\", \"\($k.cursor.theme)\"); hl.env(\"HYPRCURSOR_THEME\", \"\($k.cursor.theme)\")
hl.env(\"XCURSOR_SIZE\", \"\($k.cursor.size)\"); hl.env(\"HYPRCURSOR_SIZE\", \"\($k.cursor.size)\")"
