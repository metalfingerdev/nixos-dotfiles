import "colour" as c;
# GTK 4 and libadwaita: the CSS variables libadwaita 1.6+ reads, and the named colours older ones do
if c::slot($tweaks; "colours"; (if $tokens.gtk == "palette" then "on" else "off" end)) == "off" then "/* this theme brings its own GTK colours */" else
c::adw | map([.[0], c::slot($tweaks; .[0]; .[1])])   # a slot per libadwaita colour name
| [":root {"] + map("  --\(.[0] | gsub("_"; "-")): \(.[1]);") + ["}"] + map("@define-color \(.[0]) \(.[1]);")
| join("\n")
end
