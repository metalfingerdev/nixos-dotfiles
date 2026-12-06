import "colour" as c;
# The desktop under a theme: GTK theme, icons, cursor and fonts (set through dconf by the reload, so open
# GTK apps follow). Every key always written; the defaults are today's look.
def s($k; $d): c::slot($tweaks; $k; $d);
{ gtk: s("gtk_theme"; if .dark then "adw-gtk3-dark" else "adw-gtk3" end), icons: s("icon_theme"; "Adwaita"),
  cursor: s("cursor_theme"; "macOS"), cursorSize: s("cursor_size"; 24),
  font: s("font"; "Inter 11"), mono: s("mono_font"; "JetBrains Mono 10"), document: s("document_font"; "Source Serif 4 11"),
  scheme: (if .dark then "prefer-dark" else "prefer-light" end) }
