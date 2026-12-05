import "colour" as c;
# GTK 4 and libadwaita: the CSS variables libadwaita 1.6+ reads, and the named colours older ones do
c::adw
| [":root {"] + map("  --\(.[0] | gsub("_"; "-")): \(.[1]);") + ["}"] + map("@define-color \(.[0]) \(.[1]);")
| join("\n")
