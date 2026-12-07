import "colour" as c;
# fastfetch's logo (tokens.pictures.logo): a picture of the theme (drawn with kitty's graphics), or
# "builtin:<name>", fastfetch's own logo in the terminal's colours; the slots override it.
$tokens.pictures.logo as $l
| { source: c::slot($tweaks; "logo"; (if $l | startswith("builtin:") then $l[8:] else $l end)),
    type: c::slot($tweaks; "logo_type"; (if $l | startswith("builtin:") then "builtin" else "kitty-icat" end)) }
