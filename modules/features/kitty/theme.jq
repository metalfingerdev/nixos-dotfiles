import "colour" as c;
# kitty's colours from a palette: the window and tabs from its surfaces, the 16 terminal colours from
# colour.jq's ansi, which every tool drawing with ANSI names then follows. Every line is a slot a theme
# can tweak ($tweaks, docs/adr/0003); the slot names are kitty's own settings. Font and opacity come from the
# tokens (docs/theming-contract.md), overridable by the same slots.
. as $p
| [ ["foreground", $p.text],
    ["background", $p.surface],
    ["selection_foreground", $p.onPrimary],
    ["selection_background", $p.primary],
    ["cursor", $p.primary],
    ["cursor_text_color", $p.surface],
    ["url_color", $p.primary],
    ["active_border_color", $p.primary],
    ["inactive_border_color", $p.outline],
    ["bell_border_color", $p.warn],
    ["tab_bar_background", $p.surface],
    ["active_tab_foreground", $p.onPrimary],
    ["active_tab_background", $p.primary],
    ["inactive_tab_foreground", $p.dim],
    ["inactive_tab_background", $p.container] ]
  + (c::ansi | to_entries | map(["color\(.key)", .value]))
| map("\(.[0]) \(c::slot($tweaks; .[0]; .[1]))")
  # the font from the tokens' monospace, the background from the terminal's material (solid: opaque)
  + [ "font_family \(c::slot($tweaks; "font_family"; $tokens.type.mono))",
      "font_size \(c::slot($tweaks; "font_size"; $tokens.type.terminalSize))",
      "background_opacity \(c::slot($tweaks; "background_opacity"; $tokens.surfaces.terminal.opacity))" ]
| join("\n")
