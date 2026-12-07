import "colour" as c;
# The theme's wallpaper (tokens.pictures.wallpaper, overridable by the slot), as the island's setting (like
# features/quickshell/theme.jq): the island shows it, and one picked there becomes the theme's.
{ values: { wallpaper: c::slot($tweaks; "image"; $tokens.pictures.wallpaper) }, slots: { wallpaper: "wallpaper.image" } }
