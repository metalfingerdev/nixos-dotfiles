import "colour" as c;
# The desktop under a theme (docs/theming-contract.md): GTK theme, icons, cursor and fonts from the tokens,
# each overridable by its slot; set through dconf by the reload, so open GTK apps follow.
def s($k; $d): c::slot($tweaks; $k; $d);
$tokens as $t
| { gtk: s("gtk_theme"; if $t.gtk != "palette" then $t.gtk elif .dark then "adw-gtk3-dark" else "adw-gtk3" end),
    icons: s("icon_theme"; $t.icons), cursor: s("cursor_theme"; $t.cursor.theme), cursorSize: s("cursor_size"; $t.cursor.size),
    font: s("font"; "\($t.type.ui) \($t.type.uiSize)"), mono: s("mono_font"; "\($t.type.mono) \($t.type.monoSize)"),
    document: s("document_font"; "\($t.type.serif) \($t.type.uiSize)"),
    scheme: (if .dark then "prefer-dark" else "prefer-light" end) }
