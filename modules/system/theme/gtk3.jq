import "colour" as c;
# GTK 3's colours: libadwaita's names, which the adw-gtk3 theme (gtk.nix) draws with; a slot per name
c::adw | map([.[0], c::slot($tweaks; .[0]; .[1])]) | map("@define-color \(.[0]) \(.[1]);") | join("\n")
