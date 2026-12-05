import "colour" as c;
# GTK 3's colours: libadwaita's names, which the adw-gtk3 theme (gtk.nix) draws with
c::adw | map("@define-color \(.[0]) \(.[1]);") | join("\n")
