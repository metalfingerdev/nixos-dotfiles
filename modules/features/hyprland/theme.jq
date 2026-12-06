import "colour" as c;
# Hyprland's border colours from a palette (slots: active_border, inactive_border) (loaded by the hypr repo's
# hyprland.lua after modules/), and its geometry when a theme sets it (rounding, gaps_in, gaps_out,
# border_size, shadow_range, shadow_power, shadow_alpha); otherwise look.lua's. A reload re-runs the whole
# config, so a switch never keeps the last theme's geometry.
def byte: [., 0, 0] | c::tohex | .[1:3];
def has($k): $tweaks[$k] != null;
(["gaps_in", "gaps_out", "border_size"] | map(select(has(.)) | "\(.) = \($tweaks[.])") | join(", ")) as $general
| [ (if has("rounding") then "rounding = \($tweaks.rounding)" else empty end),
    (if has("shadow_range") or has("shadow_power") or has("shadow_alpha") then
       "shadow = { " + ([ (if has("shadow_range") then "range = \($tweaks.shadow_range)" else empty end),
                         (if has("shadow_power") then "render_power = \($tweaks.shadow_power)" else empty end),
                         (if has("shadow_alpha") then "color = 0x\($tweaks.shadow_alpha * 255 | round | byte)000000" else empty end) ]
                       | join(", ")) + " }" else empty end) ] as $decoration
| "-- the theme's borders (nixos-dotfiles' theme)
hl.config({ general = { col = {
    active_border   = { colors = { \"rgb(\(c::slot($tweaks; "active_border"; .primary) | c::bare))\" }, angle = 90 },
    inactive_border = { colors = { \"rgb(\(c::slot($tweaks; "inactive_border"; .outline) | c::bare))\" }, angle = 90 },
} } })"
+ (if $general == "" and ($decoration | length) == 0 then ""
   else "\nhl.config({ " + ([ (if $general != "" then "general = { \($general) }" else empty end),
                              (if ($decoration | length) > 0 then "decoration = { \($decoration | join(", ")) }" else empty end) ]
                            | join(", ")) + " })" end)
