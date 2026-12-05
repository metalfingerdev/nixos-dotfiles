import "colour" as c;
# kitty's colours from a palette: the window and tabs from its surfaces, the 16 terminal colours from
# colour.jq's ansi, which every tool drawing with ANSI names then follows.
. as $p
| (c::ansi | to_entries | map("color\(.key) \(.value)")) as $ansi
| [ "foreground \($p.text)",
    "background \($p.surface)",
    "selection_foreground \($p.onPrimary)",
    "selection_background \($p.primary)",
    "cursor \($p.primary)",
    "cursor_text_color \($p.surface)",
    "url_color \($p.primary)",
    "active_border_color \($p.primary)",
    "inactive_border_color \($p.outline)",
    "bell_border_color \($p.warn)",
    "tab_bar_background \($p.surface)",
    "active_tab_foreground \($p.onPrimary)",
    "active_tab_background \($p.primary)",
    "inactive_tab_foreground \($p.dim)",
    "inactive_tab_background \($p.container)" ]
  + $ansi
| join("\n")
