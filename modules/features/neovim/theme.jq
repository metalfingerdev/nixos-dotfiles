import "colour" as c;
# The palette as a Lua table for the nvim repo's after/plugin/colors.lua (tokyonight's on_colors), with
# the 16 terminal colours for its magenta and cyan. Slots: each role it writes, ansi0..ansi15.
(c::ansi) as $ansi
| [ "-- the theme's palette (nixos-dotfiles' theme), read by after/plugin/colors.lua", "return {", "    dark = \(.dark),"]
  + (to_entries | map(select((.value | type) == "string" and (.value | startswith("#")))) | map("    \(.key) = \"\(c::slot($tweaks; .key; .value))\","))
  + [ "    ansi = { " + ($ansi | to_entries | map("\"\(c::slot($tweaks; "ansi\(.key)"; .value))\"") | join(", ")) + " },", "}" ]
| join("\n")
