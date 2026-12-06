import "colour" as c;
# fastfetch's logo under a theme: a picture or a built-in logo (logo_type "builtin", e.g. "nixos", drawn in
# the terminal's colours); empty: the feature's own (its picture)
{ source: c::slot($tweaks; "logo"; ""), type: c::slot($tweaks; "logo_type"; "") }
