import "colour" as c;
# The palette as a Lua table for the nvim repo's after/plugin/colors.lua (tokyonight's on_colors), with
# the 16 terminal colours for its magenta and cyan, the float border (square when the theme's corners are,
# tokens.shape.radius 0) and whether the editor shows the terminal's material through (any but solid).
# Slots: each role it writes, ansi0..ansi15.
(c::ansi) as $ansi
| [ "-- the theme's palette (nixos-dotfiles' theme), read by after/plugin/colors.lua", "return {", "    dark = \(.dark),",
    "    border = \"\(if $tokens.shape.radius == 0 then "single" else "rounded" end)\",",
    "    transparent = \($tokens.surfaces.terminal.kind != "solid"),"]
  + (to_entries | map(select((.value | type) == "string" and (.value | startswith("#")))) | map("    \(.key) = \"\(c::slot($tweaks; .key; .value))\","))
  + [ "    ansi = { " + ($ansi | to_entries | map("\"\(c::slot($tweaks; "ansi\(.key)"; .value))\"") | join(", ")) + " },", "}" ]
| join("\n")
