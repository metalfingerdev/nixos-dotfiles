import "colour" as c;
# A theme's wallpaper as the island's setting (like features/quickshell/theme.jq): the island shows it, and
# one picked there becomes the theme's. None: whatever is up stays.
c::slot($tweaks; "image"; "") as $w
| if $w == "" then { values: {}, slots: {} } else { values: { wallpaper: $w }, slots: { wallpaper: "wallpaper.image" } } end
