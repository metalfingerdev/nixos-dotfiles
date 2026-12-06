import "colour" as c;
# Hyprland's border colours from a palette (slots: active_border, inactive_border) (loaded by the hypr repo's hyprland.lua after modules/)
"-- the theme's borders (nixos-dotfiles' theme)
hl.config({ general = { col = {
    active_border   = { colors = { \"rgb(\(c::slot($tweaks; "active_border"; .primary) | c::bare))\" }, angle = 90 },
    inactive_border = { colors = { \"rgb(\(c::slot($tweaks; "inactive_border"; .outline) | c::bare))\" }, angle = 90 },
} } })"
