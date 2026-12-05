import "colour" as c;
# Hyprland's border colours from a palette (loaded by the hypr repo's hyprland.lua after modules/)
"-- the theme's borders (nixos-dotfiles' theme)
hl.config({ general = { col = {
    active_border   = { colors = { \"rgb(\(.primary | c::bare))\" }, angle = 90 },
    inactive_border = { colors = { \"rgb(\(.outline | c::bare))\" }, angle = 90 },
} } })"
