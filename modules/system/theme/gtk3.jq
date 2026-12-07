import "colour" as c;
# GTK 3's colours: libadwaita's names, which the adw-gtk3 theme (gtk.nix) draws with; a slot per name
if c::slot($tweaks; "colours"; (if $tokens.gtk == "palette" then "on" else "off" end)) == "off" then "/* this theme brings its own GTK colours */"
else c::adw | map([.[0], c::slot($tweaks; .[0]; .[1])]) | map("@define-color \(.[0]) \(.[1]);") | join("\n") end
