# (gtk.nix puts `import "colour" as c;` and $defaults in front of this)
# The desktop under a theme: GTK theme, icons, cursor and fonts (set through dconf by the reload, so open
# GTK apps follow). Every key always written; $defaults (gtk.nix) for what the theme leaves alone.
def s($k): c::slot($tweaks; $k; $defaults[$k]);
{ gtk: c::slot($tweaks; "gtk_theme"; if .dark then "adw-gtk3-dark" else "adw-gtk3" end), icons: s("icon_theme"),
  cursor: s("cursor_theme"), cursorSize: s("cursor_size"),
  font: s("font"), mono: s("mono_font"), document: s("document_font"),
  scheme: (if .dark then "prefer-dark" else "prefer-light" end) }
